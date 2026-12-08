--!strict
-- Левая часть RA: пилюля PREVIEW, крупное имя, «РЕДКОСТЬ ТИП» цветом редкости, большой 3D-предмет
-- (Kill FX — манекен в мире перед камерой, здесь только якорь-прямоугольник), кнопки под ним и подпись источника.
-- Кнопки: Shop — цена в монетах (красная) и гемах (зелёная); Case — OPEN CASES (фиолетовая, бейдж ENTER);
-- Unobtainable — тёмная с замком; купленный — тёмная EQUIPPED. Kill FX: над кнопками REPLAY, −, +.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)

local LoadoutConfig = require(ReplicatedStorage.shared.config.LoadoutConfig)
local LoadoutTypes = require(script.Parent.Parent.LoadoutTypes)
local LoadoutView = require(script.Parent.Parent.LoadoutView)
local Strings = require(script.Parent.Parent.LoadoutStrings)
local T = require(script.Parent.Parent.LoadoutTokens)
local ItemViewport = require(script.Parent.ItemViewport)
local Prims = require(script.Parent.Prims)

local e = React.createElement
local L = T.L

export type Props = {
	state: LoadoutTypes.State,
	actions: LoadoutTypes.Actions,
}

local function label(text: string, size: number?): React.Node
	return Prims.Text({ text = text, size = size or L.btnText, font = T.Font.heavy, order = 2 })
end

local function rowContent(children: { [string]: any }): React.Node
	children.List = e("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal,
		Padding = UDim.new(0, 7),
		SortOrder = Enum.SortOrder.LayoutOrder,
		VerticalAlignment = Enum.VerticalAlignment.Center,
		HorizontalAlignment = Enum.HorizontalAlignment.Center,
	})
	return e("Frame", { BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 2 }, children)
end

-- Якорь превью Kill FX: сообщает экранный прямоугольник (манекен ставит LoadoutController).
local function PreviewAnchor(props: { size: Vector2, pos: UDim2, onRect: (Vector2, Vector2) -> () }): React.Node
	local ref = React.useRef(nil :: Frame?)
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
		end
	end, {})
	return e("Frame", {
		ref = ref,
		Name = "KillFxAnchor",
		BackgroundTransparency = 1,
		Size = UDim2.fromOffset(props.size.X, props.size.Y),
		Position = props.pos,
		AnchorPoint = Vector2.new(0.5, 0),
	})
end

local function PreviewPanel(props: Props): React.Node
	local state, actions = props.state, props.actions
	local kind = state.kind
	local item = LoadoutView.previewItem(state, kind)
	if not item then
		return nil
	end
	local style = T.Rarity[item.rarity] or T.Rarity.Common
	local owned = LoadoutView.isOwned(state, kind, item)
	local equipped = state.equipped[kind] == item.id
	local cx = L.pvX
	local mb = L.mainBtn
	local kids: { [string]: any } = {}

	kids.Pill = e("Frame", {
		BackgroundColor3 = T.Colors.pill,
		BorderSizePixel = 0,
		Size = UDim2.fromOffset(L.pillW, L.pillH),
		Position = UDim2.fromOffset(cx, L.pillY),
		AnchorPoint = Vector2.new(0.5, 0.5),
	}, {
		Corner = Prims.corner(5),
		Label = Prims.Text({ text = Strings.t("loadout.preview"), size = 9.5, font = T.Font.heavy, box = UDim2.fromScale(1, 1) }),
	})
	kids.Name = Prims.Text({
		text = item.name,
		size = L.nameSize,
		font = T.Font.heavy,
		stroke = 2.5,
		shadow = true,
		pos = UDim2.fromOffset(cx, L.nameY),
		anchor = Vector2.new(0.5, 0.5),
		z = 3,
	})
	kids.Rarity = Prims.Text({
		text = `{Strings.t("loadout.rarity." .. item.rarity)}  {LoadoutConfig.TypeLabel[kind] or ""}`,
		size = L.raritySize,
		font = T.Font.heavy,
		color = style.text,
		stroke = 1.5,
		pos = UDim2.fromOffset(cx, L.rarityY),
		anchor = Vector2.new(0.5, 0.5),
		z = 3,
	})

	local v = L.view
	if kind == "KillFx" then
		kids.View = e(PreviewAnchor, {
			size = Vector2.new(v.w, v.h),
			pos = UDim2.fromOffset(cx, v.y),
			onRect = actions.setPreviewRect,
		})
	else
		kids.View = e(ItemViewport, {
			knifeId = if kind == "Knife" or kind == "Skin" then item.id else (state.equipped.Knife or LoadoutConfig.Defaults.Knife), -- скин: модель скина
			size = Vector2.new(v.w, v.h),
			pos = UDim2.fromOffset(cx, v.y),
			anchor = Vector2.new(0.5, 0),
			spin = true,
			fill = 0.8,
			z = 1,
		})
	end

	local by = mb.y
	if kind == "KillFx" then
		local r = L.replayRow
		local rowW = r.replayW + 2 * (r.smallW + r.gap)
		local x0 = cx - rowW / 2
		kids.Replay = e(Prims.Button, {
			name = "Replay",
			size = Vector2.new(r.replayW, r.h),
			pos = UDim2.fromOffset(x0, r.y),
			color = T.Colors.dark,
			edge = T.Colors.darkEdge,
			radius = 6,
			onPress = actions.replay,
			children = { Row = rowContent({
				Icon = Prims.Icon({ key = "Play", size = Vector2.new(10, 10), order = 1 }),
				Label = label(Strings.t("loadout.replay"), 10),
			}) },
		})
		for i, sign in { "-", "+" } do
			kids["Zoom" .. i] = e(Prims.Button, {
				name = "Zoom" .. (if i == 1 then "Out" else "In"),
				size = Vector2.new(r.smallW, r.h),
				pos = UDim2.fromOffset(x0 + r.replayW + r.gap + (i - 1) * (r.smallW + r.gap), r.y),
				color = T.Colors.dark,
				edge = T.Colors.darkEdge,
				radius = 6,
				onPress = function()
					actions.zoom(if i == 1 then -1 else 1)
				end,
				children = { Label = Prims.Text({ text = sign, size = 15, font = T.Font.heavy, box = UDim2.fromScale(1, 1), z = 2 }) },
			})
		end
	end

	local caption = item.source.note or ""
	if owned then
		caption = ""
		kids.Main = e(Prims.Button, {
			name = "Equipped",
			size = Vector2.new(mb.w, mb.h),
			pos = UDim2.fromOffset(cx, by),
			anchor = Vector2.new(0.5, 0),
			color = T.Colors.dark,
			edge = T.Colors.darkEdge,
			onPress = function()
				actions.select(item.id)
			end,
			children = { Row = rowContent({
				Icon = Prims.Icon({ key = "Check", size = Vector2.new(18, 18), order = 1 }),
				Label = Prims.Text({
					text = if equipped then Strings.t("loadout.equipped") else Strings.t("loadout.equip"),
					size = 15,
					font = T.Font.heavy,
					color = T.Colors.text,
					order = 2,
				}),
			}) },
		})
	elseif item.source.kind == "Shop" then
		local w = (mb.w - L.priceGap) / 2
		kids.Coins = e(Prims.Button, {
			name = "BuyCoins",
			size = Vector2.new(w, mb.h),
			pos = UDim2.fromOffset(cx - L.priceGap / 2, by),
			anchor = Vector2.new(1, 0),
			color = T.Colors.coinBtn,
			hi = T.Colors.coinBtnHi,
			onPress = function()
				actions.buy(false)
			end,
			children = { Row = rowContent({
				Icon = Prims.Icon({ key = "Coin", size = Vector2.new(24, 24), order = 1 }),
				Label = label(Strings.num(item.source.coins or 0)),
			}) },
		})
		kids.Gems = e(Prims.Button, {
			name = "BuyGems",
			size = Vector2.new(w, mb.h),
			pos = UDim2.fromOffset(cx + L.priceGap / 2, by),
			color = T.Colors.gemBtn,
			hi = T.Colors.gemBtnHi,
			onPress = function()
				actions.buy(true)
			end,
			children = { Row = rowContent({
				Icon = Prims.Icon({ key = "Gem", size = Vector2.new(22, 22), order = 1 }),
				Label = label(Strings.num(item.source.gems or 0)),
			}) },
		})
	elseif item.source.kind == "Case" then
		kids.Cases = e(Prims.Button, {
			name = "OpenCases",
			size = Vector2.new(mb.w, mb.h),
			pos = UDim2.fromOffset(cx, by),
			anchor = Vector2.new(0.5, 0),
			color = T.Colors.cases,
			hi = T.Colors.casesHi,
			edge = T.Colors.casesHi,
			onPress = actions.openCases,
			children = {
				Row = rowContent({
					Icon = Prims.Icon({ key = "Case", size = Vector2.new(22, 22), order = 1 }),
					Label = label(Strings.t("loadout.openCases")),
				}),
				Enter = e("Frame", {
					BackgroundColor3 = T.Colors.tabOn,
					BorderSizePixel = 0,
					Size = UDim2.fromOffset(38, 14),
					Position = UDim2.new(1, -6, 0, 8),
					AnchorPoint = Vector2.new(1, 0),
					ZIndex = 3,
				}, {
					Corner = Prims.corner(3),
					Label = Prims.Text({ text = Strings.t("loadout.enter"), size = 7.5, font = T.Font.heavy, color = T.Colors.ink, box = UDim2.fromScale(1, 1), z = 4 }),
				}),
			},
		})
	else
		kids.Unobtainable = e(Prims.Button, {
			name = "Unobtainable",
			size = Vector2.new(mb.w, mb.h),
			pos = UDim2.fromOffset(cx, by),
			anchor = Vector2.new(0.5, 0),
			color = T.Colors.dark,
			edge = T.Colors.darkEdge,
			hover = 1,
			onPress = function() end,
			children = { Row = rowContent({
				Icon = Prims.Icon({ key = "Lock", size = Vector2.new(18, 18), order = 1 }),
				Label = Prims.Text({ text = Strings.t("loadout.unobtainable"), size = 15, font = T.Font.heavy, color = T.Colors.text, order = 2 }),
			}) },
		})
	end

	kids.Caption = if caption ~= ""
		then Prims.Text({
			text = caption,
			size = L.captionSize,
			font = T.Font.semi,
			color = T.Colors.textDim,
			pos = UDim2.fromOffset(cx, L.captionY),
			anchor = Vector2.new(0.5, 0.5),
		})
		else nil

	return e("Frame", {
		Name = "PreviewPanel",
		BackgroundTransparency = 1,
		Size = UDim2.fromOffset(L.pvX * 2, L.canvasH),
	}, kids)
end

return PreviewPanel
