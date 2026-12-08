--!strict
-- Окно Settings (RA B8, скрины ra_full/20–26): без дока. Сверху слева — тумблеры + «Settings» + «Changes save on their
-- own.», по центру валюта, под ней вкладки [Q] 8 вкладок [E], справа [Bksp] + красный X. Тело — активная вкладка.
-- Лобби размыто (Backdrop), открытие/закрытие — Appear (0,25 Quad Out / 0,15 Quad In), строки лесенкой.
-- ОДИН адаптивный UI: холст лобби (Canvas: UIScale = min(w/1920, h/1080), ×1,15 на таче); тело вкладки ещё
-- ужимается UIScale, если не влезает по высоте/ширине (телефон, 4:3).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)

local Kit = require(script.Parent.Parent.kit)
local Canvas = require(script.Parent.Parent.lobby.Canvas)
local Cfg = require(script.Parent.SettingsConfig)
local RowsTab = require(script.Parent.RowsTab)
local FriendsTab = require(script.Parent.FriendsTab)
local CrosshairTab = require(script.Parent.CrosshairTab)
local KeybindsTab = require(script.Parent.KeybindsTab)
local e = React.createElement

export type Props = {
	visible: boolean,
	settings: any,
	actions: any, -- set / reset / setBind / setFriendTicked / setAllFriends
	coins: number,
	gems: number,
	onClose: () -> (),
	onPlus: (() -> ())?,
}

-- Раскладка = px RA (кадр 1009; холст окна = высота/1009, см. LobbyConfig.PageBoost). Замеры — ui_v4_polish.md.
local TOP = 214 -- RA 23: верх первой строки
local TOP_CROSS = 187 -- RA 21: верх панели прицела
local CROSS_SHIFT = -98 -- RA 21: группа «панель + превью» центрирована на 98 px левее центра
local ROWS_W = 1103 -- RA: строка 1103
local TABS_TOP = 119 -- RA: верх вкладок
local CLOSE_Y = 126 -- RA: центр красного X

-- Слой вкладки при смене: новая въезжает на Motion.Px.content со стороны направления, старая уезжает в обратную
-- (её строки при этом гаснут своим Appear) — кроссфейд со сдвигом, тайминги из Motion.
local function ShiftLayer(p: { leaving: boolean, dir: number, children: any? })
	local x, xM = Kit.Motion.useMotor(if p.leaving then 0 else p.dir * Kit.Motion.Px.content)
	React.useEffect(function()
		local M = Kit.Motion
		if p.leaving then
			M.to(xM, -p.dir * M.Px.content, M.D.pageOut, M.Curve.exit[1], M.Curve.exit[2])
		else
			M.to(xM, 0, M.D.content, M.Curve.out[1], M.Curve.out[2])
		end
	end, { p.leaving })
	return e("Frame", {
		Size = UDim2.fromScale(1, 1),
		Position = x:map(function(v: number)
			return UDim2.fromOffset(v, 0)
		end),
		BackgroundTransparency = 1,
	}, p.children)
end

-- Вкладки в одну строку с заголовком (как RA на 1,9:1) — только если хватает ширины; иначе (16:9, 4:3, телефон)
-- строка вкладок опускается под заголовок, а тело — на столько же ниже. Иначе подзаголовок наезжает на вкладки.
local TABS_W = 8 * 120 + 7 * 9 + 2 * (34 + 9)
local HEADER_R = 400 -- правый край подзаголовка от края холста (edge + 18 + 104 + ширина текста ≈ 260)
local COMPACT_DROP = 64
local function tabsDrop(m: Canvas.Metrics): number
	local edge = math.clamp(m.w * 0.052, 40, 100)
	local left = m.w / 2 - TABS_W / 2
	return if left < edge + HEADER_R then COMPACT_DROP else 0
end

local function body(m: Canvas.Metrics, w: number, h: number, children: any, top: number?, shift: number?)
	local edge = math.clamp(m.w * 0.052, 40, 100)
	local t = (top or TOP) + tabsDrop(m)
	local s = math.min(1, (m.h - t - 24) / h, (m.w - 2 * edge) / w)
	-- сдвиг от центра — только если по ширине есть место (узкий экран — по центру)
	local dx = math.clamp(shift or 0, -math.max(0, (m.w - 2 * edge - w) / 2), math.max(0, (m.w - 2 * edge - w) / 2))
	return e("Frame", {
		Name = "Body",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.fromOffset(m.w / 2 + dx, t),
		Size = UDim2.fromOffset(w, h),
		BackgroundTransparency = 1,
	}, {
		Scale = e("UIScale", { Scale = s }),
		Content = e(React.Fragment, nil, children), -- { [id вкладки] = ... }: смена вкладки = новое монтирование (появление)
	})
end

local function SettingsPage(props: Props)
	local tab, setTabRaw = React.useState("Friends")
	local leaving, setLeaving = React.useState(nil :: { id: string, dir: number }?)
	local dir, setDir = React.useState(1)
	local capturing, setCapturing = React.useState(false)
	local function tabIndex(id: string): number
		for i, t in Cfg.Tabs do
			if t.id == id then
				return i
			end
		end
		return 1
	end
	local function setTab(id: string)
		if id == tab then
			return
		end
		local d = if tabIndex(id) > tabIndex(tab) then 1 else -1
		setDir(d)
		setLeaving({ id = tab, dir = d })
		setTabRaw(id)
	end
	React.useEffect(function()
		if not leaving then
			return nil
		end
		local th = task.delay(Kit.Motion.D.pageOut + 0.08, function()
			setLeaving(nil)
		end)
		return function()
			pcall(task.cancel, th)
		end
	end, { leaving } :: { any })
	local s = props.settings
	local a = props.actions

	local function tabBody(m: Canvas.Metrics, tab: string, visible: boolean): any
		if tab == "Friends" then
			local h = math.max(560, m.h - TOP - tabsDrop(m) - 30)
			return body(m, ROWS_W, h, { [tab] = e(FriendsTab, {
				settings = s,
				actions = a,
				width = ROWS_W,
				height = h,
				position = UDim2.new(),
				visible = visible,
			}) })
		elseif tab == "Crosshair" then
			return body(m, CrosshairTab.WIDTH, CrosshairTab.HEIGHT, { [tab] = e(CrosshairTab.Component, {
				settings = s,
				actions = a,
				position = UDim2.new(),
				visible = visible,
			}) }, TOP_CROSS, CROSS_SHIFT)
		elseif tab == "Keybinds" then
			return body(m, 1236, KeybindsTab.HEIGHT, { [tab] = e(KeybindsTab.Component, {
				settings = s,
				actions = a,
				width = 1236,
				position = UDim2.new(),
				visible = visible,
				onCapture = setCapturing,
			}) })
		end
		local rows = Cfg.Rows[tab] or {}
		return body(m, ROWS_W, #rows * (RowsTab.ROW_H + RowsTab.GAP), { [tab] = e(RowsTab.Component, {
			rows = rows,
			settings = s,
			actions = a,
			width = ROWS_W,
			position = UDim2.new(),
			visible = visible,
		}) })
	end

	return e("Frame", {
		Name = "SettingsPage",
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
	}, {
		Blur = e(Kit.Backdrop, { active = props.visible }),
		-- ловит клики мимо кнопок (иначе клик = бросок ножа); Modal — курсор свободен
		Catch = e("TextButton", {
			Text = "",
			AutoButtonColor = false,
			Modal = true,
			BackgroundTransparency = 1,
			Size = UDim2.fromScale(1, 1),
			ZIndex = 0,
		}),
		Canvas = e(Canvas, {
			render = function(m: Canvas.Metrics)
				local edge = math.clamp(m.w * 0.052, 40, 100)
				return {
					Head = e(Kit.Appear, { visible = props.visible, index = 0, size = UDim2.fromOffset(720, 110), position = UDim2.fromOffset(edge + 18, 35) }, {
						H = e(Kit.ScreenHeader, { icon = Kit.Tokens.Icon.toggles, title = Cfg.Text.title, subtitle = Cfg.Text.sub, position = UDim2.fromOffset(0, 10) }),
					}),
					Currency = e(Kit.Appear, {
						visible = props.visible,
						index = 0,
						size = UDim2.fromOffset(346, 60),
						anchorPoint = Vector2.new(0.5, 0),
						position = UDim2.new(0, m.w / 2, 0, 13), -- RA: плашки валюты с y 21 (кадр 1009)
					}, {
						Bar = e(Kit.CurrencyBar, { coins = props.coins, gems = props.gems, onPlus = props.onPlus }),
					}),
					Tabs = e(Kit.Appear, {
						visible = props.visible,
						index = 0,
						size = UDim2.fromOffset(1160, 50),
						anchorPoint = Vector2.new(0.5, 0),
						position = UDim2.new(0, m.w / 2, 0, TABS_TOP - 2 + tabsDrop(m)),
					}, {
						Bar = e(Kit.TabBar, {
							tabs = Cfg.Tabs,
							active = tab,
							onChange = setTab,
							tabSize = Vector2.new(120, 45), -- RA: вкладка 120×45, шаг 129
							iconSize = 48,
							textSize = 16, -- RA: прописная 9 px → 16
							gap = 9,
							bindKeys = props.visible and not capturing,
							anchorPoint = Vector2.new(0.5, 0),
							position = UDim2.new(0.5, 0, 0, 2),
						}),
					}),
					Close = e(Kit.CloseButton, {
						onClose = props.onClose,
						bindKey = false, -- Bksp закрывает LobbyClient (страница "Settings"), во время выбора клавиши — нет
						anchorPoint = Vector2.new(1, 0.5),
						position = UDim2.new(0, m.w - edge - 28, 0, CLOSE_Y),
					}),
					-- тело: текущая вкладка + уходящая (кроссфейд со сдвигом); ключ = id вкладки → экземпляры сохраняются
					Body = e("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1 }, (function()
						local layers: { [string]: any } = {}
						if leaving and leaving.id ~= tab then
							layers[leaving.id] = e(ShiftLayer, { leaving = true, dir = leaving.dir }, {
								B = tabBody(m, leaving.id, false),
							})
						end
						layers[tab] = e(ShiftLayer, { leaving = false, dir = dir }, {
							B = tabBody(m, tab, props.visible),
						})
						return layers
					end)()),
				}
			end,
		}),
	})
end

return SettingsPage
