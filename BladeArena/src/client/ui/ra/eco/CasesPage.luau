--!strict
-- Этап 5 UI: окно CASES (RA B3, скрины 03–05). Повтор RA, размеры — px RA (кадр 1009), шкала окон ui_v4_polish.
-- Слева «Your cases» (строки: 3D-иконка, редкость, ×N / цена / Ready to open), в центре 3D-модель выбранного кейса
-- (Blender, вращается мышью, F — spin) с аурой и частицами по редкости, имя, «YOU OWN N», ×1/×3, OPEN [Enter];
-- справа «What's inside» (группы по редкости с %, карточки с настоящими моделями), под ней цены в монетах и гемах.
-- Открытие: EconomyClient.openCase → событие CaseOpened → CaseOpening (общий слой лобби).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)

local Kit = require(script.Parent.Parent.kit)
local T = Kit.Tokens
local M = Kit.Motion
local EcoData = require(script.Parent.EcoData)
local Fx = require(script.Parent.Fx)
local CaseView = require(script.Parent.CaseView)
local CaseOdds = require(script.Parent.CaseOdds) -- ui-vote 30.11: шансы всех редкостей + гарантия
local Txt = require(script.Parent.Parent.lobby.parts.Txt)
local e = React.createElement
local TXT = EcoData.Text

export type Props = {
	m: any, -- Canvas.Metrics
	visible: boolean,
	eco: any, -- EconomyClient.State
	opening: boolean, -- идёт открытие (CaseOpening) — ввод окна не принимаем
}

local CasesPage = {}

-- ===== Строка кейса слева =====
local function CaseRow(p: { case: any, n: number, selected: boolean, coins: number, dailyIn: number?, order: number, onClick: () -> () })
	local c = p.case
	local look = EcoData.look(c.id)
	local rs = T.Rarity[c.rarity]
	local hov, hovM = M.useMotor(0)
	local sel, selM = M.useMotor(if p.selected then 1 else 0)
	local sc, scM = M.useMotor(1)
	React.useEffect(function()
		M.to(selM, if p.selected then 1 else 0, M.D.tab)
	end, { p.selected })
	local status: any
	if p.n > 0 then
		status = e(Txt.T, { text = TXT.readyToOpen, size = 18, font = T.Font.Bold, color = T.C.positiveHi, position = UDim2.fromOffset(146, 92), align = Enum.TextXAlignment.Left })
	elseif p.dailyIn then
		status = e(Txt.T, { text = "Free in " .. p.dailyIn, size = 18, font = T.Font.Bold, color = T.C.hint, position = UDim2.fromOffset(146, 92), align = Enum.TextXAlignment.Left })
	else
		status = e("Frame", { Position = UDim2.fromOffset(144, 88), Size = UDim2.fromOffset(160, 30), BackgroundTransparency = 1 }, {
			L = e("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, VerticalAlignment = Enum.VerticalAlignment.Center, Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }),
			I = e("ImageLabel", { Size = UDim2.fromOffset(26, 26), BackgroundTransparency = 1, Image = T.Icon.coin, LayoutOrder = 1 }),
			N = e(Txt.T, { text = T.comma(c.coins), size = 18, font = T.Font.Bold, color = if p.coins >= c.coins then T.C.white else T.C.negative, order = 2, align = Enum.TextXAlignment.Left }),
		})
	end
	return e("TextButton", {
		Name = "Row_" .. c.id,
		Size = UDim2.fromOffset(310, 140),
		BackgroundColor3 = T.C.row,
		BackgroundTransparency = 0.05,
		AutoButtonColor = false,
		Text = "",
		LayoutOrder = p.order,
		[React.Event.MouseEnter] = function()
			M.to(hovM, 1, M.D.cardHover)
			M.hover(scM, 1.02)
		end,
		[React.Event.MouseLeave] = function()
			M.to(hovM, 0, M.D.cardHover)
			M.hover(scM, 1)
		end,
		[React.Event.MouseButton1Down] = function()
			M.press(scM, 0.97)
		end,
		[React.Event.MouseButton1Up] = function()
			M.release(scM, 1)
		end,
		[React.Event.Activated] = function()
			if Kit.Scroll.clickBlocked() then
				return -- ui-fix4: отпускание после прокрутки списка
			end
			EcoData.sfx("ui_vote_pick")
			p.onClick()
		end,
	}, {
		Scale = e("UIScale", { Scale = sc }),
		Corner = e("UICorner", { CornerRadius = UDim.new(0, T.R.row) }),
		Stroke = e("UIStroke", {
			ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
			Color = sel:map(function(v: number)
				return T.C.rowStroke:Lerp(T.C.white, v)
			end),
			Thickness = sel:map(function(v: number)
				return 1 + 2 * v
			end),
		}),
		-- выбранная: градиент цвета редкости кейса (A2)
		Sel = e("Frame", {
			Size = UDim2.fromScale(1, 1),
			BackgroundColor3 = Color3.new(1, 1, 1),
			BackgroundTransparency = React.joinBindings({ s = sel, h = hov }):map(function(v: any)
				return 1 - math.max(v.s, v.h * 0.25)
			end),
			BorderSizePixel = 0,
			ZIndex = 0,
		}, {
			Corner = e("UICorner", { CornerRadius = UDim.new(0, T.R.row) }),
			Grad = e("UIGradient", { Rotation = 90, Color = ColorSequence.new(look.rowTop, look.rowBot) }),
		}),
		Icon = e("ImageLabel", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromOffset(74, 70),
			Size = UDim2.fromOffset(124, 124),
			BackgroundTransparency = 1,
			Image = look.icon,
			ScaleType = Enum.ScaleType.Fit,
		}),
		Name_ = e(Txt.T, { text = c.name, size = 25, position = UDim2.fromOffset(146, 30), align = Enum.TextXAlignment.Left }),
		Rar = e(Txt.T, { text = T.spaced(string.upper(c.rarity)), size = 14, color = rs.labelHi, position = UDim2.fromOffset(147, 62), align = Enum.TextXAlignment.Left }),
		Status = status,
		Chip = if p.n > 0
			then e("Frame", {
				AnchorPoint = Vector2.new(1, 0),
				Position = UDim2.new(1, -10, 0, 10),
				Size = UDim2.fromOffset(54, 30),
				BackgroundColor3 = T.C.white,
				BorderSizePixel = 0,
			}, {
				Corner = e("UICorner", { CornerRadius = UDim.new(0.5, 0) }),
				T = e(Txt.T, { text = "×" .. tostring(p.n), size = 18, color = T.C.textDark, box = UDim2.fromScale(1, 1) }),
			})
			else nil,
	})
end

-- ===== Группа «What's inside» =====
local function Group(p: { rarity: string, pct: number, items: { any }, order: number, appear: number })
	local rs = T.Rarity[p.rarity]
	local rows = math.ceil(#p.items / 2)
	local cards: { [string]: any } = {
		Grid = e("UIGridLayout", { CellSize = UDim2.fromOffset(150, 184), CellPadding = UDim2.fromOffset(14, 14), SortOrder = Enum.SortOrder.LayoutOrder }),
	}
	for i, it in p.items do
		local v = EcoData.item(it.kind, it.id)
		cards["C" .. i] = e(Kit.RarityCard, {
			rarity = v.rarity,
			name = v.name,
			kind = v.typeLabel,
			knife = v.knife,
			image = v.image,
			imageScale = if v.image then 0.9 else nil,
			fx = v.fx,
			size = Vector2.new(150, 184),
			layoutOrder = i,
			appearIndex = p.appear + i,
		})
	end
	return e("Frame", {
		Name = "Group_" .. p.rarity,
		Size = UDim2.fromOffset(314, 42 + 10 + rows * 198),
		BackgroundTransparency = 1,
		LayoutOrder = p.order,
	}, {
		Bar = e("Frame", {
			Size = UDim2.fromOffset(314, 42),
			BackgroundColor3 = rs.dark:Lerp(rs.label, 0.35),
			BorderSizePixel = 0,
		}, {
			Corner = e("UICorner", { CornerRadius = UDim.new(0, 8) }),
			Stroke = e("UIStroke", { Color = rs.label, Thickness = 2, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }),
			L = e(Txt.T, { text = T.spaced(string.upper(p.rarity)), size = 16, color = rs.labelHi, position = UDim2.fromOffset(14, 21), anchor = Vector2.new(0, 0.5), align = Enum.TextXAlignment.Left }),
			P = e(Txt.T, { text = EcoData.pct(p.pct), size = 22, color = rs.labelHi, position = UDim2.new(1, -12, 0, 21), anchor = Vector2.new(1, 0.5), align = Enum.TextXAlignment.Right }),
		}),
		Cards = e("Frame", { Position = UDim2.fromOffset(0, 52), Size = UDim2.new(1, 0, 1, -52), BackgroundTransparency = 1 }, cards),
	})
end

-- perf_ui_v1: группа перерисовывается только при смене кейса/данных (пропсы — примитивы и статичный пул EcoData.pools),
-- а не на каждый тик таймера окна: в «What's inside» до 59 карточек.
local GroupMemo = React.memo(Group, function(a: any, b: any): boolean
	-- Studio-замер «до/после»: workspace.BA_PerfLegacy = true — без мемо, как раньше
	if game:GetService("RunService"):IsStudio() and workspace:GetAttribute("BA_PerfLegacy") == true then
		return false
	end
	for k, v in a do
		if b[k] ~= v then
			return false
		end
	end
	for k, v in b do
		if a[k] ~= v then
			return false
		end
	end
	return true
end)

-- ===== Окно =====
function CasesPage.Body(props: Props)
	local m = props.m
	local eco = props.eco or { cases = {}, coins = 0, gems = 0, dailyAt = 0 }
	local list = EcoData.caseList()
	local firstOwned = nil
	for _, c in list do
		if (eco.cases[c.id] or 0) > 0 then
			firstOwned = c.id
			break
		end
	end
	local selected, setSelected = React.useState(firstOwned or list[1].id)
	local count, setCount = React.useState(1)
	-- витрина лобби: открыть сразу на нужном кейсе (EcoData.openCase)
	React.useEffect(function()
		local function pick(id: string?)
			EcoData.CasesNav.caseId = nil
			if id and EcoData.getCase(id) then
				setSelected(id)
			end
		end
		pick(EcoData.CasesNav.caseId)
		local conn = EcoData.CasesNav.changed:Connect(pick)
		return function()
			conn:Disconnect()
		end
	end, {})
	local pending, setPending = React.useState(false)
	local control = React.useRef(CaseView.newControl())
	local now = Txt.useNow()
	local c = EcoData.getCase(selected) or list[1]
	local look = EcoData.look(c.id)
	local rs = T.Rarity[c.rarity]
	local owned = eco.cases[c.id] or 0
	local canOpen = owned >= count and not pending and not props.opening

	-- ответ сервера на открытие: событие CaseOpened (или отказ в ShopResult) снимает «pending»
	React.useEffect(function()
		local ec = EcoData.economy()
		if not ec then
			return nil
		end
		local a = ec.CaseOpened:Connect(function()
			setPending(false)
		end)
		local b = ec.Result:Connect(function(r)
			if r.action == "caseOpen" or r.action == "caseBuy" then
				setPending(false)
				if not r.ok then
					EcoData.Toast:Fire({ text = TXT.failed .. (if r.reason then " (" .. r.reason .. ")" else ""), color = T.C.negative })
				else
					EcoData.sfx("ui_vote_pick", 1.3)
				end
			end
		end)
		return function()
			a:Disconnect()
			b:Disconnect()
		end
	end, {})

	local function open()
		if not canOpen then
			return
		end
		local ec = EcoData.economy()
		if not ec then
			return
		end
		setPending(true)
		EcoData.sfx("blade_draw", 1.2)
		ec.openCase(c.id, count)
		task.delay(4, function()
			setPending(false)
		end)
	end
	local function buy(useGems: boolean)
		local ec = EcoData.economy()
		local price = if useGems then c.gems else c.coins
		local have = if useGems then eco.gems else eco.coins
		if have < price then
			EcoData.sfx("ui_tick", 0.6)
			if useGems then
				EcoData.openShop("Gems")
			else
				EcoData.Toast:Fire({ text = string.format(TXT.notEnough, "coins"), color = T.C.negative })
			end
			return
		end
		if ec then
			setPending(true)
			ec.buyCase(c.id, 1, useGems)
			task.delay(3, function()
				setPending(false)
			end)
		end
	end

	-- клавиши: Enter — OPEN, F — spin
	React.useEffect(function()
		if not props.visible then
			return nil
		end
		local conn = UserInputService.InputBegan:Connect(function(input, processed)
			if processed or props.opening then
				return
			end
			if input.KeyCode == Enum.KeyCode.Return or input.KeyCode == Enum.KeyCode.KeypadEnter then
				open()
			elseif input.KeyCode == Enum.KeyCode.F then
				control.current.spinAt = os.clock()
				EcoData.sfx("blade_throw_1", 1.2)
			end
		end)
		return function()
			conn:Disconnect()
		end
	end, { props.visible, props.opening, canOpen, c.id, count } :: { any })

	-- раскладка (design px = px RA; кадр 1009)
	local edge = math.clamp(m.w * 0.052, 40, 100)
	local TOP = 159
	local BOT = m.h - 160
	local PH = BOT - TOP
	local leftX = edge
	local rightX = m.w - edge - 337
	local cx = (leftX + 336 + rightX) / 2
	local gap = rightX - (leftX + 336)
	local cScale = math.min(1, gap / 560)
	local vpH = math.clamp(PH - 230, 260, 480)
	local vpY = TOP + 60 + vpH / 2

	-- левая колонка
	local rows: { [string]: any } = {
		L = e("UIListLayout", { Padding = UDim.new(0, 14), SortOrder = Enum.SortOrder.LayoutOrder, HorizontalAlignment = Enum.HorizontalAlignment.Center }),
		Pad = e("UIPadding", { PaddingTop = UDim.new(0, 6), PaddingBottom = UDim.new(0, 8) }),
	}
	for i, cs in list do
		local dailyIn = nil
		if cs.id == EcoData.EconomyConfig.DailyCase.caseId and (eco.cases[cs.id] or 0) == 0 and eco.dailyAt > now then
			local left = eco.dailyAt - now
			dailyIn = if left >= 3600 then string.format("%dh %dm", left // 3600, (left % 3600) // 60) else string.format("%dm %ds", left // 60, left % 60)
		end
		rows[cs.id] = e(CaseRow, {
			case = cs,
			n = eco.cases[cs.id] or 0,
			selected = cs.id == c.id,
			coins = eco.coins,
			dailyIn = dailyIn,
			order = i,
			onClick = function()
				setSelected(cs.id)
				control.current.spinAt = os.clock()
			end,
		})
	end

	-- правая колонка: группы по редкости
	local groups: { [string]: any } = {
		L = e("UIListLayout", { Padding = UDim.new(0, 12), SortOrder = Enum.SortOrder.LayoutOrder, HorizontalAlignment = Enum.HorizontalAlignment.Center }),
		Pad = e("UIPadding", { PaddingTop = UDim.new(0, 6) }),
	}
	groups.Odds = e(CaseOdds.Header, { caseId = c.id, eco = eco, order = 0 })
	local totalH = CaseOdds.height(c.id) + 12
	local appear = 0
	for gi, o in EcoData.odds(c.id) do
		local items = EcoData.pools[o.rarity] or {}
		groups[o.rarity] = e(GroupMemo, { key = c.id .. o.rarity, rarity = o.rarity, pct = o.pct, items = items, order = gi, appear = appear })
		appear += #items
		totalH += 42 + 10 + math.ceil(#items / 2) * 198 + 12
	end

	local coinsOk = eco.coins >= c.coins
	local gemsOk = eco.gems >= c.gems
	local disabled = owned < count

	return e(React.Fragment, nil, {
		Left = e(Kit.Appear, { visible = props.visible, index = 1, size = UDim2.fromOffset(336, PH), position = UDim2.fromOffset(leftX, TOP) }, {
			P = e(Kit.Panel, { size = UDim2.fromScale(1, 1) }, {
				Title = e(Txt.T, { text = TXT.yourCases, size = 23, position = UDim2.fromOffset(22, 33), anchor = Vector2.new(0, 0.5), align = Enum.TextXAlignment.Left }),
				List = e(Kit.Scroll.Frame, { -- ui-fix4: плавная прокрутка кита (колесо, перетаскивание, свайп с инерцией, резиновый край)
					-- ui-fix3 23.11: прокрутка шире контента панели на её внутренний отступ (12 px с каждой стороны) —
					-- строки 310 и карточки 2×150+14 упирались в край, белая рамка выбранной строки и hover-scale обрезались
					Position = UDim2.fromOffset(-12, 62),
					Size = UDim2.new(1, 24, 1, -70),
					BackgroundTransparency = 1,
					BorderSizePixel = 0,
					ScrollBarThickness = 4,
					ScrollBarImageColor3 = T.C.textCaps,
					CanvasSize = UDim2.fromOffset(0, #list * 154 + 14),
					ScrollingDirection = Enum.ScrollingDirection.Y,
				}, rows),
			}),
		}),
		Center = e(Kit.Appear, { visible = props.visible, index = 2, size = UDim2.fromOffset(600, PH + 40), anchorPoint = Vector2.new(0.5, 0), position = UDim2.fromOffset(cx, TOP), pad = 80 }, {
			W = e("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0), Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1 }, {
			Scale = e("UIScale", { Scale = cScale }),
			Hint = e(Txt.T, { text = if m.touch then TXT.dragHintTouch else TXT.dragHint, size = 18, font = T.Font.Bold, color = T.C.textSecondary, stroke = 1.5, position = UDim2.fromOffset(300, 56), anchor = Vector2.new(0.5, 0.5) }),
			Glow = if look.aura then e(Fx.Glow, { color = look.aura, size = vpH * 1.25, position = UDim2.fromOffset(300, vpY - TOP), transparency = 0.45 }) else nil,
			Rays = if look.aura then e(Fx.Rays, { color = look.aura, size = vpH * 1.5, position = UDim2.fromOffset(300, vpY - TOP), transparency = 0.72, spin = 3 }) else nil,
			FxBack = e(Fx.Emitter, { key = c.id, kind = look.fx, color = look.aura, size = Vector2.new(640, vpH * 1.1), anchorPoint = Vector2.new(0.5, 0.5), position = UDim2.fromOffset(300, vpY - TOP), rate = if look.fx == "petals" then 7 else 5, active = props.visible }),
			Case = e(CaseView.View, {
				key = c.id,
				caseId = c.id,
				size = UDim2.fromOffset(600, vpH),
				anchorPoint = Vector2.new(0.5, 0.5),
				position = UDim2.fromOffset(300, vpY - TOP),
				drag = true,
				control = control.current,
			}),
			Name_ = e(Txt.T, { text = c.name, size = 54, stroke = 3, position = UDim2.fromOffset(300, PH - 130), anchor = Vector2.new(0.5, 0.5) }),
			Sub = e("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(300, PH - 91), Size = UDim2.fromOffset(500, 24), BackgroundTransparency = 1 }, {
				L = e("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Center, VerticalAlignment = Enum.VerticalAlignment.Center, Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }),
				R = e(Txt.T, { text = T.spaced(string.upper(c.rarity)), size = 18, color = rs.labelHi, stroke = 1.5, order = 1 }),
				D = e(Txt.T, { text = "·", size = 18, stroke = 1.5, order = 2 }),
				O = e(Txt.T, { text = if owned > 0 then string.format(TXT.youOwn, owned) else TXT.noneYet, size = 18, stroke = 1.5, color = if owned > 0 then T.C.white else rs.labelHi, order = 3 }),
			}),
			Row = e("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(300, PH - 28), Size = UDim2.fromOffset(560, 74), BackgroundTransparency = 1 }, {
				L = e("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Center, VerticalAlignment = Enum.VerticalAlignment.Center, Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }),
				X1 = e(Kit.Button, { variant = if disabled then "disabled" elseif count == 1 then "yellow" else "grey", size = Vector2.new(66, 56), text = "×1", textSize = 22, layoutOrder = 1, onClick = function()
					setCount(1)
					EcoData.sfx("ui_vote_pick")
				end }),
				X3 = e(Kit.Button, { variant = if disabled and count ~= 3 and owned < 3 then "disabled" elseif count == 3 then "yellow" else "grey", size = Vector2.new(66, 56), text = "×3", textSize = 22, layoutOrder = 2, onClick = function()
					setCount(3)
					EcoData.sfx("ui_vote_pick")
				end }),
				Sp = e("Frame", { Size = UDim2.fromOffset(8, 1), BackgroundTransparency = 1, LayoutOrder = 3 }),
				Open = e(Kit.Button, { variant = "green", disabled = not canOpen, locked = owned < count, size = Vector2.new(285, 70), text = TXT.open, textSize = 40, layoutOrder = 4, idleSweep = if canOpen then 3 else nil, onClick = open }),
				Sp2 = e("Frame", { Size = UDim2.fromOffset(6, 1), BackgroundTransparency = 1, LayoutOrder = 5 }),
				Key = if m.touch then nil else e(Kit.KeyHint, { label = "Enter", layoutOrder = 6 }),
			}),
			}),
		}),
		Right = e(Kit.Appear, { visible = props.visible, index = 3, size = UDim2.fromOffset(337, PH + 78), position = UDim2.fromOffset(rightX, TOP) }, {
			P = e(Kit.Panel, { size = UDim2.fromOffset(337, PH) }, {
				Title = e(Txt.T, { text = TXT.whatsInside, size = 23, position = UDim2.fromOffset(22, 33), anchor = Vector2.new(0, 0.5), align = Enum.TextXAlignment.Left }),
				List = e(Kit.Scroll.Frame, { -- ui-fix4: плавная прокрутка кита (колесо, перетаскивание, свайп с инерцией, резиновый край)
					key = c.id,
					-- ui-fix3 23.11: прокрутка шире контента панели на её внутренний отступ (12 px с каждой стороны) —
					-- строки 310 и карточки 2×150+14 упирались в край, белая рамка выбранной строки и hover-scale обрезались
					Position = UDim2.fromOffset(-12, 62),
					Size = UDim2.new(1, 24, 1, -70),
					BackgroundTransparency = 1,
					BorderSizePixel = 0,
					ScrollBarThickness = 4,
					ScrollBarImageColor3 = T.C.textCaps,
					CanvasSize = UDim2.fromOffset(0, totalH + 14),
					ScrollingDirection = Enum.ScrollingDirection.Y,
				}, groups),
			}),
			Coins = e(Kit.Button, {
				variant = if coinsOk then "yellow" else "red",
				size = Vector2.new(152, 54),
				icon = T.Icon.coin,
				iconSize = 36,
				text = T.comma(c.coins),
				textSize = 26,
				position = UDim2.fromOffset(10, PH + 13),
				onClick = function()
					buy(false)
				end,
			}),
			Gems = e(Kit.Button, {
				variant = if gemsOk then "green" else "red",
				size = Vector2.new(152, 54),
				icon = T.Icon.gem,
				iconSize = 36,
				text = T.comma(c.gems),
				textSize = 26,
				position = UDim2.fromOffset(175, PH + 13),
				onClick = function()
					buy(true)
				end,
			}),
		}),
	})
end

-- Подзаголовок окна: «N cases ready to open»
function CasesPage.subtitle(eco: any): string
	local n = EcoData.casesOwned(eco)
	if n == 0 then
		return TXT.noCases
	elseif n == 1 then
		return TXT.caseReady
	end
	return string.format(TXT.casesReady, n)
end

return CasesPage
