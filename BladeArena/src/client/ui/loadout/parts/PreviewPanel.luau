--!nonstrict
-- Превью Loadout в стиле Snowboard (ui-snowstyle 20.11) = левая карточка окна LOCKER Snowboard: большая карточка
-- цвета редкости (градиент, рамка, точки, блик), сверху пилюля РЕДКОСТИ и ярлык EQUIPPED, «сцена» с 3D-ножом
-- (ItemViewport: покачивание, потяни — поверни), ИМЯ крупно, строка источника, главная кнопка (ActionButton).
-- Kill FX: сцена — «окно» в мир (манекен LoadoutController стоит в мире за GUI): карточка без заливки в сцене,
-- якорь сообщает экранный прямоугольник (actions.setPreviewRect + дырка в затемнении окна); над кнопкой REPLAY − +.
-- Кнопки по источнику: купленный — EQUIP (зелёная, блик) / EQUIPPED; Shop — монеты (зелёная BUY, серая если не
-- хватает) + гемы (синяя); Case — OPEN CASES (оранжевая, ярлык ENTER); Event — UNOBTAINABLE (серая, замок).
-- Смена предмета: «поп» 0.96 → 1 и белая вспышка, появление — выезд слева (как Snowboard).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)

local snow = script.Parent.Parent.Parent.snowstyle
local Theme = require(snow.Theme)
local Style = require(snow.util.Style)
local StrokeText = require(snow.components.StrokeText)
local ActionButton = require(snow.components.ActionButton)
local RarityFrame = require(snow.components.RarityFrame)
local Badge = require(snow.components.Badge)
local Dots = require(snow.components.Dots)
local Shine = require(snow.components.Shine)
local useTween = require(snow.hooks.useTween)

local LoadoutConfig = require(ReplicatedStorage.shared.config.LoadoutConfig)
local LoadoutTypes = require(script.Parent.Parent.LoadoutTypes)
local LoadoutView = require(script.Parent.Parent.LoadoutView)
local Strings = require(script.Parent.Parent.LoadoutStrings)
local T = require(script.Parent.Parent.LoadoutTokens)
local ItemViewport = require(script.Parent.ItemViewport)

local e = React.createElement
local L = T.L

export type Props = {
	state: LoadoutTypes.State,
	actions: LoadoutTypes.Actions,
	onHole: ((Vector2?, Vector2?) -> ())?, -- Kill FX: экранный прямоугольник сцены (дырка в затемнении окна)
}

local function icon(image: string, s: number)
	return e("ImageLabel", { Name = "Icon", Image = image, BackgroundTransparency = 1, ScaleType = Enum.ScaleType.Fit, Size = UDim2.fromOffset(s, s), LayoutOrder = 1 })
end

-- цвет вертикального градиента редкости в точке t (0 — верх, 1 — низ)
local function fillAt(rarity: string, t: number): Color3
	local f = Style.RarityFill(rarity)
	if t <= 0.5 then
		return f[1]:Lerp(f[2], t * 2)
	end
	return f[2]:Lerp(f[3], (t - 0.5) * 2)
end

-- кусок карточки (Kill FX: карточка вокруг прозрачной сцены)
local function slab(rarity, y0: number, y1: number, x0: number, x1: number, roundTop: boolean?, roundBottom: boolean?)
	local ph = L.ph
	return e("Frame", {
		Size = UDim2.fromOffset(x1 - x0, y1 - y0),
		Position = UDim2.fromOffset(x0, y0),
		BackgroundColor3 = Color3.new(1, 1, 1),
		BorderSizePixel = 0,
		ZIndex = 0,
	}, {
		Corner = (roundTop or roundBottom) and e("UICorner", { CornerRadius = UDim.new(0, 24) }) or nil,
		Fill = e("UIGradient", { Color = Theme.Seq({ fillAt(rarity, y0 / ph), fillAt(rarity, y1 / ph) }), Rotation = 90 }),
		-- прямой край там, где кусок стыкуется с соседним
		Square = (roundTop or roundBottom) and e("Frame", {
			Size = UDim2.new(1, 0, 0, 26),
			Position = if roundTop then UDim2.new(0, 0, 1, -26) else UDim2.fromOffset(0, 0),
			BackgroundColor3 = if roundTop then fillAt(rarity, y1 / ph) else fillAt(rarity, y0 / ph),
			BorderSizePixel = 0,
			ZIndex = 0,
		}) or nil,
	})
end

-- якорь сцены Kill FX: сообщает экранный прямоугольник
local function Anchor(props)
	local ref = React.useRef(nil)
	React.useEffect(function()
		local f = ref.current
		if not f then
			return nil
		end
		local function report()
			props.onRect(f.AbsolutePosition, f.AbsoluteSize)
		end
		report()
		local a = f:GetPropertyChangedSignal("AbsolutePosition"):Connect(report)
		local b = f:GetPropertyChangedSignal("AbsoluteSize"):Connect(report)
		return function()
			a:Disconnect()
			b:Disconnect()
			if props.onGone then
				props.onGone()
			end
		end
	end, {})
	return e("Frame", { ref = ref, Name = "KillFxAnchor", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 1 })
end

-- кнопки под превью
local function buttons(state, actions, kind: string, item, owned: boolean, equipped: boolean)
	local kids = {}
	local cx = L.pw / 2
	if owned then
		kids.Main = e(ActionButton, {
			name = if equipped then "Equipped" else "Equip",
			look = if equipped then "equipped" else "equip",
			text = Strings.t(if equipped then "loadout.equipped" else "loadout.equip"),
			size = UDim2.fromOffset(L.btnW, L.btnH),
			position = UDim2.fromOffset(cx, L.btnY),
			textSize = L.btnText,
			corner = 18,
			shine = not equipped,
			icon = if equipped and T.Icons.Check ~= "" then icon(T.Icons.Check, 36) else nil,
			onActivated = function()
				actions.select(item.id)
			end,
			zIndex = 6,
		})
		return kids
	end
	local src = item.source or {}
	if src.kind == "Shop" then
		local w = (L.btnW - L.priceGap) / 2
		local can = state.coins >= (src.coins or 0)
		kids.Coins = e(ActionButton, {
			name = "BuyCoins",
			look = if can then "buy" else "locked",
			text = Strings.num(src.coins or 0),
			size = UDim2.fromOffset(w, L.btnH),
			position = UDim2.fromOffset(cx - L.priceGap / 2 - w / 2, L.btnY),
			textSize = 30,
			corner = 18,
			shine = can,
			icon = icon(T.Icons.Coin, 40),
			onActivated = function()
				actions.buy(false)
			end,
			zIndex = 6,
		})
		local gemsOk = state.gems >= (src.gems or 0)
		kids.Gems = e(ActionButton, {
			name = "BuyGems",
			look = if gemsOk then "blue" else "locked",
			text = Strings.num(src.gems or 0),
			size = UDim2.fromOffset(w, L.btnH),
			position = UDim2.fromOffset(cx + L.priceGap / 2 + w / 2, L.btnY),
			textSize = 30,
			corner = 18,
			icon = icon(T.Icons.Gem, 36),
			onActivated = function()
				actions.buy(true)
			end,
			zIndex = 6,
		})
	elseif src.kind == "Case" then
		kids.Cases = e(ActionButton, {
			name = "OpenCases",
			look = "shop",
			text = Strings.t("loadout.openCases"),
			size = UDim2.fromOffset(L.btnW, L.btnH),
			position = UDim2.fromOffset(cx, L.btnY),
			textSize = L.btnText,
			corner = 18,
			shine = true,
			icon = if T.Icons.Case ~= "" then icon(T.Icons.Case, 40) else nil,
			onActivated = actions.openCases,
			zIndex = 6,
		})
		kids.Enter = e(Badge, {
			kind = "tag",
			text = Strings.t("loadout.enter"),
			fill = Style.Button.blue.fill,
			edge = Style.Button.blue.edge,
			size = UDim2.fromOffset(84, 26),
			position = UDim2.fromOffset(cx + L.btnW / 2 - 6, L.btnY - L.btnH / 2 - 6),
			anchor = Vector2.new(1, 0.5),
			rotation = 4,
			textSize = 17,
			zIndex = 8,
		})
	else
		kids.Unobtainable = e(ActionButton, {
			name = "Unobtainable",
			look = "locked",
			text = Strings.t("loadout.unobtainable"),
			size = UDim2.fromOffset(L.btnW, L.btnH),
			position = UDim2.fromOffset(cx, L.btnY),
			textSize = 28,
			corner = 18,
			disabled = true,
			icon = icon(T.Icons.Lock, 40),
			zIndex = 6,
		})
	end
	return kids
end

local function PreviewPanel(props: Props)
	local state, actions = props.state, props.actions
	local kind = state.kind
	local item = LoadoutView.previewItem(state, kind)
	local slide, animSlide = useTween(0)
	local pop, animPop = useTween(1)
	local flash, animFlash = useTween(1)
	React.useEffect(function()
		animSlide(1, 0.4, Enum.EasingStyle.Quint, Enum.EasingDirection.Out, 0)
	end, {})
	local key = kind .. "|" .. (if item then item.id else "")
	React.useEffect(function()
		animPop(1, 0.3, Enum.EasingStyle.Back, Enum.EasingDirection.Out, 0.96)
		animFlash(1, 0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, 0.55)
	end, { key })
	if not item then
		return nil
	end
	local rarity = item.rarity
	local owned = LoadoutView.isOwned(state, kind, item)
	local equipped = (if kind == "Skin" then LoadoutView.equippedSkin(state) else state.equipped[kind]) == item.id
	local killFx = kind == "KillFx"
	local PW, PH, SW = L.pw, L.ph, L.pw - L.inX * 2
	local stageBottom = L.stageY + L.stageH

	local body: { [string]: any } = {
		Scale = e("UIScale", { Scale = pop }),
		Rim = e(RarityFrame, { rarity = rarity, thickness = 3 }),
	}
	if killFx then
		-- карточка вокруг прозрачной сцены: верх, низ, две боковые полосы
		body.Corner = e("UICorner", { CornerRadius = UDim.new(0, 24) })
		body.Top = slab(rarity, 0, L.stageY, 0, PW, true, false)
		body.Bottom = slab(rarity, stageBottom, PH, 0, PW, false, true)
		body.Left = slab(rarity, L.stageY, stageBottom, 0, L.inX)
		body.Right = slab(rarity, L.stageY, stageBottom, PW - L.inX, PW)
	else
		body.Corner = e("UICorner", { CornerRadius = UDim.new(0, 24) })
		body.Fill = e("UIGradient", { Color = Theme.Seq(Style.RarityFill(rarity)), Rotation = 90 })
		body.Dots = e(Dots, { tile = 140, corner = 24, zIndex = 0 })
	end
	body.Stage = e("Frame", {
		Name = "Stage",
		Size = UDim2.fromOffset(SW, L.stageH),
		Position = UDim2.fromOffset(L.inX, L.stageY),
		BackgroundColor3 = Theme.Color.InkDeep,
		BackgroundTransparency = if killFx then 1 else 0.72,
		ZIndex = 2,
	}, {
		Corner = e("UICorner", { CornerRadius = UDim.new(0, 20) }),
		Edge = killFx and e("UIStroke", { Color = Style.RarityEdge(rarity), Thickness = 3, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }) or nil,
		Spot = not killFx and e("Frame", {
			Size = UDim2.fromOffset(L.stageH - 70, L.stageH - 70),
			Position = UDim2.fromScale(0.5, 0.5),
			AnchorPoint = Vector2.new(0.5, 0.5),
			BackgroundColor3 = Color3.new(1, 1, 1),
			BackgroundTransparency = 0.82,
			ZIndex = 1,
		}, { Corner = e("UICorner", { CornerRadius = UDim.new(1, 0) }) }) or nil,
		View = if killFx
			then e(Anchor, {
				onRect = function(pos, size)
					actions.setPreviewRect(pos, size)
					if props.onHole then
						props.onHole(pos, size)
					end
				end,
				onGone = function()
					if props.onHole then
						props.onHole(nil, nil)
					end
				end,
			})
			else e(ItemViewport, {
				knifeId = item.id,
				size = Vector2.new(SW, L.stageH),
				pos = UDim2.fromScale(0.5, 0.5),
				anchor = Vector2.new(0.5, 0.5),
				spin = true,
				fill = 0.8,
				z = 3,
			}),
		Lock = not owned and e("ImageLabel", {
			Name = "Lock",
			Image = T.Icons.Lock,
			BackgroundTransparency = 1,
			ScaleType = Enum.ScaleType.Fit,
			Size = UDim2.fromOffset(L.lockSize, L.lockSize),
			Position = UDim2.fromOffset(SW - 12, 10),
			AnchorPoint = Vector2.new(1, 0),
			ZIndex = 6,
		}) or nil,
	})
	body.Rarity = e("Frame", {
		Size = UDim2.fromOffset(L.pill.X, L.pill.Y),
		Position = UDim2.fromOffset(L.inX, L.pillY),
		BackgroundColor3 = Theme.Color.Ink,
		ZIndex = 5,
	}, {
		Corner = e("UICorner", { CornerRadius = UDim.new(1, 0) }),
		Edge = e(RarityFrame, { rarity = rarity, thickness = 2 }),
		Label = e(StrokeText, {
			text = string.upper(Style.RarityName(rarity)),
			textSize = 22,
			color = Style.RarityColor(rarity),
			thickness = 1.5,
		}),
	})
	body.Equipped = equipped and e(Badge, {
		kind = "tag",
		text = Strings.t("loadout.equipped"),
		size = UDim2.fromOffset(L.tag.X, L.tag.Y),
		position = UDim2.fromOffset(PW - L.inX, L.pillY),
		anchor = Vector2.new(1, 0),
		rotation = 0,
		textSize = 18,
		zIndex = 6,
	}) or nil
	body.Name = e(StrokeText, {
		text = string.upper(item.name),
		textSize = L.nameSize,
		scaled = true,
		minSize = 24,
		thickness = 3,
		size = UDim2.fromOffset(SW, L.nameH),
		position = UDim2.fromOffset(L.inX, L.nameY),
		zIndex = 5,
	})
	local note = if owned then "" else (item.source and item.source.note or "")
	body.Src = e(StrokeText, {
		text = if note ~= "" then note else `{string.upper(Style.RarityName(rarity))} {LoadoutConfig.TypeLabel[kind] or ""}`,
		textSize = 20,
		thickness = 1.5,
		scaled = true,
		minSize = 12,
		color = if note ~= "" then nil else Theme.Text.Muted,
		size = UDim2.fromOffset(SW - 16, L.srcH),
		position = UDim2.fromOffset(L.inX + 8, L.srcY),
		zIndex = 5,
	})
	if killFx then
		local rowW = L.replayW + 2 * (L.smallW + L.rowGap)
		local x0 = PW / 2 - rowW / 2
		body.Replay = e(ActionButton, {
			name = "Replay",
			look = "blue",
			text = Strings.t("loadout.replay"),
			size = UDim2.fromOffset(L.replayW, L.rowH),
			position = UDim2.fromOffset(x0 + L.replayW / 2, L.rowY),
			textSize = 24,
			corner = 14,
			icon = if T.Icons.Play ~= "" then icon(T.Icons.Play, 26) else nil,
			onActivated = actions.replay,
			zIndex = 6,
		})
		for i, sign in { "-", "+" } do
			body["Zoom" .. i] = e(ActionButton, {
				name = if i == 1 then "ZoomOut" else "ZoomIn",
				look = "blue",
				text = sign,
				size = UDim2.fromOffset(L.smallW, L.rowH),
				position = UDim2.fromOffset(x0 + L.replayW + L.rowGap + (i - 1) * (L.smallW + L.rowGap) + L.smallW / 2, L.rowY),
				textSize = 32,
				corner = 14,
				onActivated = function()
					actions.zoom(if i == 1 then -1 else 1)
				end,
				zIndex = 6,
			})
		end
	end
	for k, v in buttons(state, actions, kind, item, owned, equipped) do
		body[k] = v
	end
	body.Shine = not killFx and e(Shine, { corner = 24, half = Theme.ShineCfg.HalfCard, index = 1, pause = 1, zIndex = 8 }) or nil
	body.Flash = not killFx and e("Frame", {
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Color3.new(1, 1, 1),
		BackgroundTransparency = flash,
		ZIndex = 9,
		Interactable = false,
	}, { Corner = e("UICorner", { CornerRadius = UDim.new(0, 24) }) }) or nil

	return e("Frame", {
		Name = "PreviewPanel",
		Size = UDim2.fromOffset(PW, PH),
		Position = slide:map(function(s)
			return UDim2.fromOffset(L.px - (1 - s) * 40, L.py)
		end),
		BackgroundTransparency = 1,
	}, {
		Body = e("Frame", {
			Name = "Body",
			Size = UDim2.fromOffset(PW, PH),
			Position = UDim2.fromScale(0.5, 0.5),
			AnchorPoint = Vector2.new(0.5, 0.5),
			BackgroundColor3 = Color3.new(1, 1, 1),
			BackgroundTransparency = if killFx then 1 else 0,
		}, body),
	})
end

return PreviewPanel
