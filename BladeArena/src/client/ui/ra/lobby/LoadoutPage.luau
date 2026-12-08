--!nonstrict
-- B2. Loadout v4 — повтор RA 02_loadout: слева крупная 3D-модель надетого/выбранного (KnifeViewport, drag to turn,
-- F — inspect), EQUIPPED, имя 56, «EPIC KNIFE»; справа панель: колонка категорий KNIVES / SKINS / KILL FX (Q/E),
-- шапка «Knives · N / M owned», фильтры, сетка RarityCard с настоящими моделями, замками и ценами (LoadoutConfig).
-- Выбор/экипировка/покупка — через LoadoutController (Zap loadout-события). Анимации — кит (Appear, hover, вкладки).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)
local LoadoutConfig = require(ReplicatedStorage.shared.config.LoadoutConfig)
local Kit = require(script.Parent.Parent.kit)
local LobbyConfig = require(script.Parent.LobbyConfig)
local Canvas = require(script.Parent.Canvas)
local PageFrame = require(script.Parent.parts.PageFrame)
local Txt = require(script.Parent.parts.Txt)
local V = require(script.Parent.LoadoutView4)
local Slide = require(script.Parent.parts.Slide)
local LoadoutTokens = require(script.Parent.Parent.Parent.loadout.LoadoutTokens)
local KnifeWorldPreview = require(script.Parent.Parent.Parent.Parent.loadout.KnifeWorldPreview)
local e = React.createElement
local T = Kit.Tokens
local M = Kit.Motion
local TXT = LobbyConfig.Text

local KIND_TITLE = { Knife = "KNIVES", Skin = "SKINS", KillFx = "KILL FX" }
local KIND_HEAD = { Knife = "Knives", Skin = "Skins", KillFx = "Kill Effects" }
local CARD = Vector2.new(150, 185)
local GAP = 8

-- loadfix 22.11: большое превью ножа — настоящая модель в мире (KnifeWorldPreview), иначе прежний KnifeViewport
local WORLD = LobbyConfig.LoadoutWorldPreview ~= false

-- У скина есть эффект KnifeFxV5 (SKIN_FX или атрибут на модели скина) — бейдж «+ FX» на карточке, как RA
local function hasFx(key: string?): boolean
	if not key then
		return false
	end
	return Kit.VfxBadge.has(key) -- ui-fix4: общий хелпер кита (тот же бейдж в Cases/Shop/Pass)
end

local function killFxImage(id: string): string
	local t = (LoadoutTokens.KillFxThumbs :: any)[id]
	return if t and t ~= "" then t else T.Icon.skull
end

-- ===== Колонка категорий =====
local function CatCard(p)
	local hov, hovM = M.useMotor(0)
	local sel, selM = M.useMotor(if p.selected then 1 else 0)
	React.useEffect(function()
		M.to(selM, if p.selected then 1 else 0, M.D.tab)
	end, { p.selected })
	local st = T.Rarity[p.rarity] or T.Rarity.Common
	return e("TextButton", {
		Name = "Cat_" .. p.kind,
		Size = UDim2.fromOffset(128, 148),
		BackgroundColor3 = sel:map(function(s)
			return T.hex("#16181E"):Lerp(T.C.white, s)
		end),
		AutoButtonColor = false,
		Text = "",
		BorderSizePixel = 0,
		LayoutOrder = p.order,
		[React.Event.MouseEnter] = function()
			M.to(hovM, 1, M.D.hover)
		end,
		[React.Event.MouseLeave] = function()
			M.to(hovM, 0, M.D.hover)
		end,
		[React.Event.Activated] = p.onClick,
	}, {
		C = e("UICorner", { CornerRadius = UDim.new(0, 10) }),
		Sc = e("UIScale", {
			Scale = hov:map(function(h)
				return 1 + 0.03 * h
			end),
		}),
		Art = e("Frame", {
			Position = UDim2.fromOffset(8, 8),
			Size = UDim2.fromOffset(112, 74),
			BackgroundColor3 = T.C.white,
			BorderSizePixel = 0,
			ClipsDescendants = true,
		}, {
			C = e("UICorner", { CornerRadius = UDim.new(0, 8) }),
			G = e("UIGradient", { Rotation = 90, Color = ColorSequence.new(st.artTop, st.artBot) }),
			Knife = if p.knife then e(Kit.KnifeViewport, { key = p.knife, knife = p.knife, sway = 14 }) else nil,
			Img = if p.knife then nil else e("ImageLabel", {
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromScale(0.5, 0.5),
				Size = UDim2.fromOffset(64, 64),
				BackgroundTransparency = 1,
				Image = p.image,
			}),
		}),
		Title = e(Txt.T, {
			text = KIND_TITLE[p.kind],
			size = 23, -- RA: прописная 13 px → 23 (ui-polish)
			color = sel:map(function(s)
				return T.C.white:Lerp(T.C.textDark, s)
			end),
			box = UDim2.new(1, 0, 0, 26),
			position = UDim2.fromOffset(0, 90),
		}),
		Sub = e(Txt.T, {
			text = p.sub,
			size = 16, -- RA: прописная 9 px → 16
			font = T.Font.Bold,
			color = sel:map(function(s)
				return T.C.equipped:Lerp(T.hex("#2B830D"), s)
			end),
			box = UDim2.new(1, -8, 0, 20),
			position = UDim2.fromOffset(4, 117),
			truncate = true,
		}),
		Check = e("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.new(1, -6, 0, 6),
			Size = UDim2.fromOffset(26, 26),
			BackgroundColor3 = T.C.equipped,
			BorderSizePixel = 0,
			ZIndex = 3,
		}, {
			C = e("UICorner", { CornerRadius = UDim.new(0.5, 0) }),
			S = e("UIStroke", { Color = T.C.white, Thickness = 2 }),
			T = e(Txt.T, { text = "✓", size = 15, box = UDim2.fromScale(1, 1), z = 3 }),
		}),
	})
end

-- ===== Фильтры =====
local FILTER_FADE = 56 -- design px затухания края ленты фильтров

local function FilterChip(p)
	local a, aM = M.useMotor(if p.active then 1 else 0)
	React.useEffect(function()
		M.to(aM, if p.active then 1 else 0, M.D.tab)
	end, { p.active })
	local tw = game:GetService("TextService"):GetTextSize(p.label, 16, Enum.Font.BuilderSansExtraBold, Vector2.new(1000, 100)).X
	return e("TextButton", {
		Name = "F_" .. p.id,
		Size = UDim2.fromOffset(math.max(116, math.ceil(tw) + 40), 36), -- RA: «All» 116×35
		BackgroundColor3 = a:map(function(v)
			return T.C.tabIdle:Lerp(T.C.white, v)
		end),
		AutoButtonColor = false,
		Text = "",
		BorderSizePixel = 0,
		LayoutOrder = p.order,
		[React.Event.Activated] = p.onClick,
	}, {
		C = e("UICorner", { CornerRadius = UDim.new(0, T.R.tab) }),
		S = e("UIStroke", { Color = T.C.tabIdleStroke, Thickness = 1, Transparency = a }),
		T = e(Txt.T, {
			text = p.label,
			size = 16,
			color = a:map(function(v)
				return T.C.white:Lerp(T.C.textDark, v)
			end),
			box = UDim2.new(1, 0, 1, -4),
		}),
		Bar = e("Frame", {
			AnchorPoint = Vector2.new(0.5, 1),
			Position = UDim2.new(0.5, 0, 1, -3),
			Size = UDim2.fromOffset(40, 4),
			BackgroundColor3 = T.C.tabBar,
			BackgroundTransparency = a:map(function(v)
				return 1 - v
			end),
			BorderSizePixel = 0,
		}, { C = e("UICorner", { CornerRadius = UDim.new(0.5, 0) }) }),
	})
end

-- ===== Превью слева =====
local function priceButtons(p, item, kind)
	local src = item.source
	local out = {}
	if src.kind == "Shop" and not item.default then
		local coins, gems = src.coins or 0, src.gems or 0
		out.Coins = e(Kit.Button, {
			variant = if p.state.coins >= coins then "yellow" else "red",
			size = Vector2.new(190, 64),
			text = T.comma(coins),
			textSize = 26,
			icon = T.Icon.coin,
			iconSize = 44,
			shine = true,
			layoutOrder = 1,
			onClick = function()
				p.actions.buyItem(kind, item.id, false)
			end,
		})
		out.Gems = e(Kit.Button, {
			variant = if p.state.gems >= gems then "blue" else "red",
			size = Vector2.new(150, 64),
			text = T.comma(gems),
			textSize = 26,
			icon = T.Icon.gem,
			iconSize = 44,
			shine = true,
			layoutOrder = 2,
			onClick = function()
				p.actions.buyItem(kind, item.id, true)
			end,
		})
	elseif src.kind == "Case" then
		out.Case = e(Kit.Button, {
			variant = "green",
			size = Vector2.new(250, 64),
			text = TXT.openCases,
			textSize = 24,
			icon = T.Icon.case_daily,
			iconSize = 50,
			shine = true,
			layoutOrder = 1,
			onClick = function()
				p.actions.dock("Cases")
			end,
		})
	else
		out.Locked = e(Kit.Button, {
			variant = "disabled",
			disabled = true,
			locked = true,
			size = Vector2.new(250, 64),
			text = TXT.unobtainable,
			textSize = 22,
			layoutOrder = 1,
		})
	end
	return out
end

local function Preview(p)
	local state, kind, item = p.state, p.kind, p.item
	local drag = React.useRef({ yaw = 0, inspectT0 = nil :: number? }).current
	local holder = React.useRef(nil)
	local owned = item and V.isOwned(state, kind, item)
	local equipped = item and item.id == V.equippedId(state, kind)
	local st = T.Rarity[item and item.rarity or "Common"] or T.Rarity.Common
	local modelKey = V.modelKey(state, kind, item)
	local W = p.width

	-- F — inspect: полный оборот модели за 1,1 с (Quad InOut)
	React.useEffect(function()
		local conn = UserInputService.InputBegan:Connect(function(input, gp)
			if gp or input.KeyCode ~= Enum.KeyCode.F then
				return
			end
			-- ui-fix3 23.11: оборот считают сами вьюпорты в кадре отрисовки (KnifeViewport/KnifeWorldPreview.dragYaw);
			-- раньше шаг шёл через task.wait() — угол обновлялся не в такт отрисовке и «подлагивал»
			drag.inspectT0 = os.clock()
		end)
		return function()
			conn:Disconnect()
		end
	end, {})
	-- Kill FX: экранный прямоугольник превью для манекена в мире
	React.useEffect(function()
		local f = holder.current
		if kind ~= "KillFx" or not f then
			return nil
		end
		local function push()
			-- AbsolutePosition — в координатах GUI (ниже полосы Roblox), луч манекена — в координатах вьюпорта
			local inset = game:GetService("GuiService"):GetGuiInset()
			p.actions.setPreviewRect(f.AbsolutePosition + inset, f.AbsoluteSize)
		end
		push()
		local c1 = f:GetPropertyChangedSignal("AbsolutePosition"):Connect(push)
		local c2 = f:GetPropertyChangedSignal("AbsoluteSize"):Connect(push)
		return function()
			c1:Disconnect()
			c2:Disconnect()
		end
	end, { kind })

	-- loadfix: нож/скин — настоящая модель в мире перед камерой (частицы KnifeFxV5 видны, ViewportFrame их не рисует)
	local worldOn = WORLD and kind ~= "KillFx" and modelKey ~= nil and p.visible ~= false
	React.useEffect(function()
		local f = holder.current
		if not worldOn or not f then
			KnifeWorldPreview.hide()
			return nil
		end
		KnifeWorldPreview.show(modelKey, drag)
		local function push()
			local inset = game:GetService("GuiService"):GetGuiInset()
			KnifeWorldPreview.setRect(f.AbsolutePosition + inset, f.AbsoluteSize)
		end
		push()
		local c1 = f:GetPropertyChangedSignal("AbsolutePosition"):Connect(push)
		local c2 = f:GetPropertyChangedSignal("AbsoluteSize"):Connect(push)
		return function()
			c1:Disconnect()
			c2:Disconnect()
		end
	end, { worldOn, modelKey } :: { any })
	React.useEffect(function()
		return function()
			KnifeWorldPreview.hide()
		end
	end, {})

	local dragging = React.useRef(nil)
	local label = string.upper(item and item.rarity or "") .. "  " .. (LoadoutConfig.TypeLabel[kind] or "")
	local note: string? = nil
	if item and not owned then
		note = item.source.note
	elseif item and kind == "Skin" and item.knife ~= state.equipped.Knife then
		local k = LoadoutConfig.get("Knife", item.knife)
		if k and not V.isOwned(state, "Knife", k) then
			note = string.format(TXT.needKnife, k.name)
		end
	end
	local buttons = {}
	if item and not owned then
		buttons = priceButtons(p, item, kind)
	elseif item and not equipped then
		buttons.Equip = e(Kit.Button, {
			variant = "green",
			size = Vector2.new(230, 64),
			text = TXT.equip,
			textSize = 28,
			shine = true,
			layoutOrder = 1,
			sfx = "ui_equip",
			onClick = function()
				p.actions.equipItem(kind, item.id)
			end,
		})
	end
	local modelH = math.clamp(p.height - 470, 260, 420)
	return e("Frame", { Name = "Preview", Size = UDim2.fromOffset(W, p.height), BackgroundTransparency = 1 }, {
		Status = if equipped
			then e("Frame", {
				AnchorPoint = Vector2.new(0.5, 0),
				Position = UDim2.new(0.5, 0, 0, 0),
				Size = UDim2.fromOffset(160, 32),
				BackgroundColor3 = T.C.equipped,
				BorderSizePixel = 0,
			}, {
				C = e("UICorner", { CornerRadius = UDim.new(0, 8) }),
				T = e(Txt.T, { text = "✓  " .. TXT.equipped, size = 16, color = T.hex("#123D05"), box = UDim2.fromScale(1, 1) }),
			})
			else nil,
		Name = e(Txt.T, {
			text = item and item.name or "",
			size = 68, -- RA: прописная 38 px → 68 (ui-polish)
			stroke = 3.5,
			box = UDim2.new(1, 0, 0, 76),
			position = UDim2.fromOffset(0, 44),
			truncate = true,
		}),
		Rarity = e(Txt.T, {
			text = T.spaced(label),
			size = 18, -- RA: прописная 10 px → 18
			color = st.labelHi,
			stroke = 2,
			box = UDim2.new(1, 0, 0, 22),
			position = UDim2.fromOffset(0, 123),
		}),
		Model = e("Frame", {
			ref = holder,
			AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.new(0.5, 0, 0, 156),
			Size = UDim2.fromOffset(math.min(W, 680), modelH),
			BackgroundTransparency = 1,
		}, {
			K = if modelKey and not worldOn
				then e(Kit.KnifeViewport, {
					key = modelKey,
					knife = modelKey,
					sway = 20,
					speed = 6,
					fit = true,
					tilt = 20,
					drag = drag,
				})
				else nil,
			-- drag to turn (мышь и палец)
			Drag = e("TextButton", {
				Size = UDim2.fromScale(1, 1),
				BackgroundTransparency = 1,
				Text = "",
				AutoButtonColor = false,
				ZIndex = 3,
				[React.Event.InputBegan] = function(_, input)
					if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
						dragging.current = { x = input.Position.X, yaw = drag.yaw, input = input }
					end
				end,
				[React.Event.InputChanged] = function(_, input)
					local d = dragging.current
					if d and (input.UserInputType == Enum.UserInputType.MouseMovement or input == d.input) then
						drag.yaw = d.yaw + (input.Position.X - d.x) * 0.6
					end
				end,
				[React.Event.InputEnded] = function(_, input)
					if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
						dragging.current = nil
					end
				end,
			}),
		}),
		Hint = e("Frame", {
			AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.new(0.5, 0, 0, 156 + modelH + 14),
			Size = UDim2.fromOffset(0, 30),
			AutomaticSize = Enum.AutomaticSize.X,
			BackgroundTransparency = 1,
		}, {
			L = e("UIListLayout", {
				FillDirection = Enum.FillDirection.Horizontal,
				VerticalAlignment = Enum.VerticalAlignment.Center,
				Padding = UDim.new(0, 10),
				SortOrder = Enum.SortOrder.LayoutOrder,
			}),
			K = if p.touch then nil else e(Kit.KeyHint, { label = "F", layoutOrder = 1 }),
			T = e(Txt.T, {
				text = if p.touch then TXT.dragToTurn else TXT.inspect .. "  ·  " .. TXT.dragToTurn,
				size = 16, -- RA: прописная 9 px → 16
				font = T.Font.Bold,
				color = T.C.textSecondary,
				stroke = 1.5,
				order = 2,
			}),
		}),
		Buttons = e("Frame", {
			AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.new(0.5, 0, 0, 156 + modelH + 62),
			Size = UDim2.fromOffset(0, 64),
			AutomaticSize = Enum.AutomaticSize.X,
			BackgroundTransparency = 1,
		}, {
			L = e("UIListLayout", {
				FillDirection = Enum.FillDirection.Horizontal,
				Padding = UDim.new(0, 14),
				SortOrder = Enum.SortOrder.LayoutOrder,
			}),
			B = e(React.Fragment, nil, buttons),
		}),
		Note = if note
			then e(Txt.T, {
				text = note,
				size = 16,
				font = T.Font.Bold,
				color = T.C.textSecondary,
				stroke = 1.5,
				box = UDim2.new(1, 0, 0, 20),
				position = UDim2.fromOffset(0, 156 + modelH + 136),
			})
			else nil,
	})
end

-- ===== Страница =====
local function LoadoutPage(props)
	local state, actions = props.state, props.actions
	local kind = state.kind
	local skinSel, setSkinSel = React.useState(nil)
	local filters, setFilters = React.useState({ Knife = "All", Skin = state.equipped.Knife or "All", KillFx = "All" })
	-- ui-fix3: затухание краёв ленты фильтров (X — левый край, Y — правый; 1 = полностью прозрачный край)
	local filterFade, setFilterFade = React.useBinding(Vector2.zero)
	local updFilterFade = React.useCallback(function(sf: ScrollingFrame)
		-- считаем в экранных px по самим чипам (не зависит от единиц CanvasPosition под UIScale холста):
		-- сколько ленты спрятано слева и справа от окна прокрутки
		local parent = sf.Parent :: GuiObject?
		local localW = if parent then parent.Size.X.Offset else 0
		local r = if localW > 0 then sf.AbsoluteSize.X / localW else 1
		local fadePx = FILTER_FADE * r
		local lo, hi = math.huge, -math.huge
		for _, c in (sf:FindFirstChild("Content") or sf):GetChildren() do -- ui-fix4: чипы внутри Content Kit.Scroll.Frame
			if c:IsA("GuiObject") and c.Visible then
				lo = math.min(lo, c.AbsolutePosition.X)
				hi = math.max(hi, c.AbsolutePosition.X + c.AbsoluteSize.X)
			end
		end
		if lo == math.huge then
			setFilterFade(Vector2.zero)
			return
		end
		local wl = sf.AbsolutePosition.X
		local wr = wl + sf.AbsoluteWindowSize.X
		local hidL, hidR = math.max(0, wl - lo), math.max(0, hi - wr)
		setFilterFade(Vector2.new(math.clamp(hidL / fadePx, 0, 1), math.clamp(hidR / fadePx, 0, 1)))
	end, {})
	local filter = filters[kind] or "All"

	local selectedId
	if kind == "Skin" then
		selectedId = skinSel or V.equippedId(state, "Skin")
	else
		selectedId = state.preview[kind] or V.equippedId(state, kind)
	end
	local item = LoadoutConfig.get(kind, selectedId) or LoadoutConfig.get(kind, V.equippedId(state, kind))

	local function onCard(id)
		if kind == "Skin" then
			setSkinSel(id)
			local it = LoadoutConfig.get("Skin", id)
			if it and V.isOwned(state, "Skin", it) and id ~= V.equippedId(state, "Skin") then
				actions.equipItem("Skin", id)
			end
		else
			actions.select(id)
		end
	end

	return e(PageFrame.Frame, {
		page = "Loadout",
		visible = props.visible ~= false,
		coins = state.coins,
		gems = state.gems,
		badges = LobbyConfig.StubBadges,
		blur = kind ~= "KillFx" and not WORLD, -- Kill FX и нож в мире: фон размывает DepthOfField (предмет в фокусе)
		onClose = actions.close,
		onDock = actions.dock,
		onPlus = function()
			actions.dock("Shop")
		end,
		render = function(m: Canvas.Metrics)
			local visible = props.visible ~= false
			local edge = math.clamp(m.w * 0.052, 40, 100)
			local panelW = math.clamp(m.w - 2 * edge - 560, 700, 842)
			local panelX = m.w - edge - panelW
			-- RA 02 (кадр 1009; холст окна = высота/1009): панель 841 × 784 с y 90, низ на 135 выше низа кадра
			local top = 90
			local panelH = math.max(m.h - 135 - top, 480)
			local gridX = 150 + 24
			local gridW = panelW - gridX - 26
			local cols = math.max(2, math.floor((gridW + GAP) / (CARD.X + GAP)))
			local previewW = panelX - edge - 30

			-- категории
			local eqKnife = LoadoutConfig.get("Knife", V.equippedId(state, "Knife"))
			local eqSkin = LoadoutConfig.get("Skin", V.equippedId(state, "Skin"))
			local eqFx = LoadoutConfig.get("KillFx", V.equippedId(state, "KillFx"))
			local cats = {
				Knife = e(CatCard, {
					kind = "Knife",
					order = 1,
					selected = kind == "Knife",
					rarity = eqKnife and eqKnife.rarity,
					sub = eqKnife and eqKnife.name or "",
					knife = eqKnife and eqKnife.id,
					onClick = function()
						actions.setKind("Knife")
					end,
				}),
				Skin = e(CatCard, {
					kind = "Skin",
					order = 2,
					selected = kind == "Skin",
					rarity = eqSkin and eqSkin.rarity,
					sub = eqSkin and eqSkin.name or "",
					knife = eqSkin and eqSkin.id,
					onClick = function()
						actions.setKind("Skin")
					end,
				}),
				KillFx = e(CatCard, {
					kind = "KillFx",
					order = 3,
					selected = kind == "KillFx",
					rarity = eqFx and eqFx.rarity,
					sub = eqFx and eqFx.name or "",
					image = killFxImage(eqFx and eqFx.id or "Default"),
					onClick = function()
						actions.setKind("KillFx")
					end,
				}),
			}

			-- фильтры
			local chips = {}
			for i, f in V.filters(kind) do
				chips[f.id] = e(FilterChip, {
					id = f.id,
					label = f.label,
					order = i,
					active = f.id == filter,
					onClick = function()
						local n = table.clone(filters)
						n[kind] = f.id
						setFilters(n)
					end,
				})
			end

			-- сетка
			local cards = {}
			local list = V.cards(state, kind, filter, item and item.id)
			for i, c in list do
				local it = c.item
				local knifeKey = if kind == "KillFx" then nil else V.modelKey(state, kind, it)
				local price = nil
				if not c.owned and it.source.kind == "Shop" then
					price = { icon = T.Icon.coin, text = T.comma(it.source.coins or 0), color = T.C.coinText }
				end
				cards[it.id] = e(Kit.RarityCard, {
					rarity = it.rarity,
					name = it.name, -- loadfix: тип ножа в подписи не пишем (как RA)
					knife = knifeKey,
					fx = kind == "Skin" and hasFx(knifeKey),
					image = if kind == "KillFx" then killFxImage(it.id) else nil,
					imageScale = if kind == "KillFx" then 0.9 else nil, -- ui-fix3: превью Kill FX (KillFxThumbs), не череп
					locked = not c.owned,
					equipped = c.equipped,
					selected = c.selected and not c.equipped,
					year = if it.event then "2026" else nil,
					price = price,
					layoutOrder = i,
					appearIndex = i, -- сетка появляется лесенкой
					onClick = function()
						onCard(it.id)
					end,
				})
			end
			local rows = math.ceil(#list / cols)
			local owned, total = V.ownedCount(state, kind)

			return {
				Preview = e(Kit.Appear, {
					visible = visible,
					index = 1,
					size = UDim2.fromOffset(previewW, panelH + 60),
					position = UDim2.fromOffset(edge + 10, top + 54), -- RA: EQUIPPED с y 144
				}, {
					P = e(Preview, {
						key = kind,
						state = state,
						actions = actions,
						kind = kind,
						item = item,
						width = previewW,
						height = panelH + 60,
						touch = m.touch,
						visible = visible,
					}),
				}),
				Panel = e(Slide, {
					visible = visible,
					index = 2,
					size = UDim2.fromOffset(panelW, panelH),
					position = UDim2.fromOffset(panelX, top),
				}, {
					Bg = e("Frame", {
						Size = UDim2.fromScale(1, 1),
						BackgroundColor3 = T.C.panel,
						BackgroundTransparency = 0.08,
						BorderSizePixel = 0,
						ZIndex = 0, -- фон под всем содержимым панели
					}, { C = e("UICorner", { CornerRadius = UDim.new(0, T.R.panel) }) }),
					Col = e("Frame", {
						Position = UDim2.fromOffset(8, 8),
						Size = UDim2.new(0, 150, 1, -16),
						BackgroundColor3 = T.hex("#07090B"),
						BorderSizePixel = 0,
					}, {
						C = e("UICorner", { CornerRadius = UDim.new(0, 10) }),
						Pad = e("UIPadding", { PaddingTop = UDim.new(0, 16) }),
						L = e("UIListLayout", {
							HorizontalAlignment = Enum.HorizontalAlignment.Center,
							Padding = UDim.new(0, 20),
							SortOrder = Enum.SortOrder.LayoutOrder,
						}),
						Cats = e(React.Fragment, nil, cats),
						Keys = e("Frame", { Size = UDim2.fromOffset(128, 32), BackgroundTransparency = 1, LayoutOrder = 4 }, {
							L = e("UIListLayout", {
								FillDirection = Enum.FillDirection.Horizontal,
								HorizontalAlignment = Enum.HorizontalAlignment.Center,
								Padding = UDim.new(0, 10),
								SortOrder = Enum.SortOrder.LayoutOrder,
							}),
							Q = if m.touch then nil else e(Kit.KeyHint, { label = "Q", layoutOrder = 1 }),
							E = if m.touch then nil else e(Kit.KeyHint, { label = "E", layoutOrder = 2 }),
						}),
					}),
					Head = e(Txt.T, {
						text = KIND_HEAD[kind],
						size = 32, -- RA: прописная 18 px → 32
						box = UDim2.fromOffset(300, 36),
						position = UDim2.fromOffset(gridX, 22),
						align = Enum.TextXAlignment.Left,
					}),
					Owned = e(Txt.T, {
						text = `{owned} / {total} {TXT.owned}`,
						size = 18, -- RA: прописная 10 px → 18
						font = T.Font.Bold,
						color = T.C.textSecondary,
						box = UDim2.fromOffset(200, 36),
						anchor = Vector2.new(1, 0),
						position = UDim2.new(1, -26, 0, 22),
						align = Enum.TextXAlignment.Right,
					}),
					-- ui-fix3 23.11 (Daniil): лента фильтров затухает по краям, когда есть что прокручивать. UIGradient на
					-- ScrollingFrame не действует на детей, поэтому обёртка — CanvasGroup; сила затухания каждого края
					-- пропорциональна оставшейся прокрутке (0..FADE px) — край проявляется/гаснет плавно, без скачка.
					Filters = e("CanvasGroup", {
						Position = UDim2.fromOffset(gridX, 70),
						Size = UDim2.fromOffset(gridW, 46),
						BackgroundTransparency = 1,
						BorderSizePixel = 0,
					}, {
						Fade = e("UIGradient", {
							Transparency = filterFade:map(function(v: Vector2)
								local f = math.clamp(FILTER_FADE / math.max(gridW, 1), 0.01, 0.3)
								return NumberSequence.new({
									NumberSequenceKeypoint.new(0, v.X),
									NumberSequenceKeypoint.new(f, 0),
									NumberSequenceKeypoint.new(1 - f, 0),
									NumberSequenceKeypoint.new(1, v.Y),
								})
							end),
						}),
						Scroll = e(Kit.Scroll.Frame, { -- ui-fix4: плавная прокрутка кита (колесо, перетаскивание, свайп с инерцией, резиновый край)
							Size = UDim2.fromScale(1, 1),
							BackgroundTransparency = 1,
							BorderSizePixel = 0,
							ScrollBarThickness = 0,
							ScrollingDirection = Enum.ScrollingDirection.X,
							AutomaticCanvasSize = Enum.AutomaticSize.X,
							CanvasSize = UDim2.new(),
							[React.Change.CanvasPosition] = updFilterFade,
							[React.Change.AbsoluteCanvasSize] = updFilterFade,
							[React.Change.AbsoluteWindowSize] = updFilterFade,
						}, {
							L = e("UIListLayout", {
								FillDirection = Enum.FillDirection.Horizontal,
								Padding = UDim.new(0, 10),
								SortOrder = Enum.SortOrder.LayoutOrder,
							}),
							Chips = e(React.Fragment, nil, chips),
						}),
					}),
					Grid = e(Kit.Scroll.Frame, { -- ui-fix4: плавная прокрутка кита (колесо, перетаскивание, свайп с инерцией, резиновый край)
						key = kind .. filter,
						-- ui-fix3 23.11: запас под hover (подъём 4 + scale 1,03 + обводка) и бейдж «снаружи» карточки —
						-- раньше верхний ряд и левая колонка обрезались краем ScrollingFrame (отступ был 6 px)
						Position = UDim2.fromOffset(gridX - 12, 116),
						Size = UDim2.new(0, gridW + 26, 1, -124),
						BackgroundTransparency = 1,
						BorderSizePixel = 0,
						ScrollBarThickness = 5,
						ScrollBarImageColor3 = T.hex("#6A6D77"),
						CanvasSize = UDim2.fromOffset(0, rows * (CARD.Y + GAP) + 24),
						ScrollingDirection = Enum.ScrollingDirection.Y,
					}, {
						Pad = e("UIPadding", { PaddingLeft = UDim.new(0, 12), PaddingTop = UDim.new(0, 14) }),
						G = e("UIGridLayout", {
							CellSize = UDim2.fromOffset(CARD.X, CARD.Y),
							CellPadding = UDim2.fromOffset(GAP, GAP),
							FillDirectionMaxCells = cols,
							SortOrder = Enum.SortOrder.LayoutOrder,
						}),
						Cards = e(React.Fragment, nil, cards),
					}),
				}),
			}
		end,
	})
end

return LoadoutPage
