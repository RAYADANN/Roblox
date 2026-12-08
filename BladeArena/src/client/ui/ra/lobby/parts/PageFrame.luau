--!strict
-- B0. Каркас страницы меню (Loadout, Cases, Tasks, Pass, Ranked; Shop/Settings — без дока, с красным X):
-- лобби размыто (Backdrop 0→20, 0,25 Quad Out), сверху валютная плашка, слева сверху заголовок, внизу док с Leave.
-- Открытие: контент fade + 20 px снизу, панели лесенкой (Appear); закрытие 0,15 Quad In.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)
local Kit = require(script.Parent.Parent.Parent.kit)
local LobbyConfig = require(script.Parent.Parent.LobbyConfig)
local Canvas = require(script.Parent.Parent.Canvas)
local Dock = require(script.Parent.Dock)
local e = React.createElement

export type Props = {
	page: string,
	visible: boolean,
	coins: number,
	gems: number,
	badges: { [string]: number },
	blur: boolean?, -- false — без размытия (Kill FX: манекен в фокусе)
	onClose: () -> (),
	onDock: (id: string) -> (),
	onPlus: (() -> ())?,
	render: (m: Canvas.Metrics) -> any, -- содержимое страницы (в design px холста)
	subtitle: string?, -- этап 5: подзаголовок вместо LobbyConfig (Cases: «3 cases ready to open»)
	noHeader: boolean?, -- этап 5: Shop — без заголовка (RA B7)
	noClose: boolean?, -- этап 5: Shop рисует свой X в ряду вкладок
	overlay: ((m: Canvas.Metrics) -> any)?, -- этап 5: слой поверх дока и валюты (открытие кейса)
	hidden: any?, -- perf v2: binding<boolean> — окно скрыто (под полным затемнением открытия кейса)
}

local PageFrame = {}

-- Держит компонент смонтированным, пока играет закрытие.
function PageFrame.usePresence(visible: boolean, outTime: number): boolean
	local mounted, setMounted = React.useState(visible)
	React.useEffect(function()
		if visible then
			setMounted(true)
			return nil
		end
		local th = task.delay(outTime, function()
			setMounted(false)
		end)
		return function()
			pcall(task.cancel, th)
		end
	end, { visible })
	return mounted or visible
end

function PageFrame.Frame(props: Props)
	-- звук открытия / закрытия окна (первый монтаж с visible = true тоже считается открытием)
	local wasVisible = React.useRef(false)
	React.useEffect(function()
		if props.visible ~= wasVisible.current then
			wasVisible.current = props.visible
			if props.visible then
				Kit.Sfx.play(if props.page == "Shop" then "ui_shop_open" else "ui_open") -- Daniil: Shop Bell open
			else
				Kit.Sfx.close()
			end
		end
		return nil
	end, { props.visible })
	local info = LobbyConfig.Pages[props.page] or { title = props.page, sub = "", icon = Kit.Tokens.Icon.knife }
	local noDock = LobbyConfig.NoDockPages[props.page] == true
	return e("Frame", {
		Name = "Page_" .. props.page,
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		Visible = if props.hidden then props.hidden:map(function(h: boolean)
			return not h
		end) else nil,
	}, {
		Blur = e(Kit.Backdrop, { active = props.visible and props.blur ~= false }),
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
					Head = if props.noHeader then nil else e(Kit.Appear, { visible = props.visible, index = 0, size = UDim2.fromOffset(720, 110), position = UDim2.fromOffset(edge + 18, 35) }, { -- RA: прописная заголовка с y 59, «L» с x 217
						H = e(Kit.ScreenHeader, { icon = info.icon, title = info.title, subtitle = props.subtitle or info.sub, position = UDim2.fromOffset(0, 10) }),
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
					Body = e(React.Fragment, nil, props.render(m)),
					Dock = if noDock
						then nil
						else e(Kit.Appear, {
							visible = props.visible,
							index = 3,
							size = UDim2.fromOffset(m.w, 150),
							position = UDim2.new(0, 0, 0, m.h - 150),
						}, {
							D = e(Dock, {
								page = props.page,
								badges = props.badges,
								onClick = props.onDock,
								onLeave = props.onClose,
								position = UDim2.new(0.5, 0, 1, -18),
							}),
						}),
					Close = if noDock and not props.noClose
						then e(Kit.CloseButton, {
							onClose = props.onClose,
							bindKey = false, -- Bksp обрабатывает LobbyClient
							anchorPoint = Vector2.new(1, 0.5),
							position = UDim2.new(0, m.w - edge - 28, 0, 126), -- RA: центр X на y 126
						})
						else nil,
					Overlay = if props.overlay then e(React.Fragment, nil, props.overlay(m)) else nil,
				}
			end,
		}),
	})
end

-- Пустая страница-заготовка: заголовок + «Coming soon» по центру.
function PageFrame.Stub(props: Props)
	return e(PageFrame.Frame, {
		page = props.page,
		visible = props.visible,
		coins = props.coins,
		gems = props.gems,
		badges = props.badges,
		onClose = props.onClose,
		onDock = props.onDock,
		onPlus = props.onPlus,
		render = function(m: Canvas.Metrics)
			local info = LobbyConfig.Pages[props.page]
			return {
				Soon = e(Kit.Appear, {
					visible = props.visible,
					index = 1,
					size = UDim2.fromOffset(640, 300),
					anchorPoint = Vector2.new(0.5, 0.5),
					position = UDim2.new(0, m.w / 2, 0, m.h * 0.47),
				}, {
					P = e(Kit.Panel, { size = UDim2.fromScale(1, 1), soft = true }, {
						Icon = e("ImageLabel", {
							AnchorPoint = Vector2.new(0.5, 0),
							Position = UDim2.new(0.5, 0, 0, 22),
							Size = UDim2.fromOffset(130, 130),
							BackgroundTransparency = 1,
							Image = if info then info.icon else Kit.Tokens.Icon.lock,
						}),
						T = e("TextLabel", {
							Position = UDim2.fromOffset(0, 160),
							Size = UDim2.new(1, 0, 0, 52),
							BackgroundTransparency = 1,
							FontFace = Kit.Tokens.Font.ExtraBold,
							Text = LobbyConfig.Text.soon,
							TextSize = 44,
							TextColor3 = Kit.Tokens.C.white,
						}),
						S = e("TextLabel", {
							Position = UDim2.fromOffset(0, 214),
							Size = UDim2.new(1, 0, 0, 24),
							BackgroundTransparency = 1,
							FontFace = Kit.Tokens.Font.Bold,
							Text = LobbyConfig.Text.soonSub,
							TextSize = 17,
							TextColor3 = Kit.Tokens.C.textSecondary,
						}),
					}),
				}),
			}
		end,
	})
end

return PageFrame
