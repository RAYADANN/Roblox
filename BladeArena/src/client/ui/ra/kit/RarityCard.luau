--!strict
-- B2/A2. Карточка предмета: верх — арт на фоне редкости (градиент + лучи у Epic/Legendary/Mythic + мягкое
-- свечение), низ — полоса #191C25: слово редкости КАПС цветом редкости + имя (без типа предмета, как RA; loadfix 22.11).
-- Рамка цвета редкости; у Mythic — радужная (UIGradient 7 ключей, вращение, цикл 3 с).
-- Метки: «+VFX» (Kit.VfxBadge), год; закрыт — арт затемнён + замок; надет — белая рамка 3 + зелёная внутренняя +
-- скошенный ярлык EQUIPPED. Hover: подъём 4 px + scale 1,03 + белая рамка, замок в кольце (0,10 Quad Out).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)

local Tokens = require(script.Parent.Tokens)
local Motion = require(script.Parent.Motion)
local KnifeViewport = require(script.Parent.KnifeViewport)
local VfxBadge = require(script.Parent.VfxBadge)
local Scroll = require(script.Parent.Scroll)
local e = React.createElement

export type Props = {
	rarity: Tokens.Rarity,
	name: string,
	kind: string?, -- не показывается (loadfix 22.11: как в RA — только слово редкости и имя; проп оставлен для совместимости)
	image: string?,
	imageScale: number?,
	knife: string?, -- ключ KnifeModel ("Kunai" / "Kunai@Grave"): вместо картинки — настоящая 3D-модель (KnifeViewport)
	locked: boolean?,
	equipped: boolean?,
	fx: boolean?,
	year: string?,
	size: Vector2?,
	selected: boolean?,
	onClick: (() -> ())?,
	layoutOrder: number?,
	position: UDim2?,
	-- этап 3 (Loadout): цена закрытого предмета под замком — { icon = Tokens.Icon.coin, text = "2,500", color? }
	price: { icon: string?, text: string, color: Color3? }?,
	-- ui-polish: порядковый номер в сетке — карточки появляются лесенкой (Motion.D.stagger), scale 0,9→1 + подъём
	appearIndex: number?,
	-- perf_ui_v1: 3D-нож качается всегда (карточка-герой: reveal кейса); иначе статичный кадр + покачивание под курсором
	live: boolean?,
	noHover: boolean?, -- perf_ui_v1: без покачивания под курсором (плитки ленты рулетки)
	-- perf v2 24.11 (плитки ленты рулетки): арт — обычный Frame с обрезкой вместо вложенного CanvasGroup
	-- (лента сама CanvasGroup; 48–144 вложенных групп перерисовывались вместе с ней). Отличие — несколько пикселей
	-- лучей в скруглённых углах арта.
	flatArt: boolean?,
	pin: number?, -- perf v2: прогрев 3D-ножа (KnifeViewport.pin)
	-- case-smooth 01.12 (Daniil: «подписи не видно»): крупные подписи для ленты/reveal кейса — свой размер слова
	-- редкости и имени (имя ужимается под ширину до 70 %, не обрезается), доля нижней полосы
	rarSize: number?,
	nameSize: number?,
	stripFrac: number?,
}

-- perf v4 28.11: один общий таймер радужной рамки на все Mythic-карточки (раньше — свой RenderStepped у каждой;
-- лента рулетки ×3 и сетка кейса — десятки подписок). Общий binding + счётчик ссылок: подписка живёт, пока на экране
-- есть хоть одна Mythic-карточка. Studio-замер «до»: workspace.BA_PerfLegacy = true — снова таймер на карточку.
local spinRot, setSpinRot = React.createBinding(0)
local spinUsers = 0
local spinConn: RBXScriptConnection? = nil
local spinT = 0

local function spinAcquire()
	spinUsers += 1
	if not spinConn then
		spinConn = RunService.RenderStepped:Connect(function(dt)
			spinT = (spinT + dt / 3) % 1
			setSpinRot(spinT * 360)
		end)
	end
end

local function spinRelease()
	spinUsers -= 1
	if spinUsers <= 0 then
		spinUsers = 0
		if spinConn then
			spinConn:Disconnect()
			spinConn = nil
		end
	end
end

local function legacySpin(): boolean
	return RunService:IsStudio() and workspace:GetAttribute("BA_PerfLegacy") == true
end

local function useSpin(enabled: boolean)
	local legacy = React.useMemo(legacySpin, {})
	local rot, setRot = React.useBinding(0)
	React.useEffect(function()
		if not enabled then
			return nil
		end
		if not legacy then
			spinAcquire()
			return spinRelease
		end
		local t = 0
		local conn = RunService.RenderStepped:Connect(function(dt)
			t = (t + dt / 3) % 1
			setRot(t * 360)
		end)
		return function()
			conn:Disconnect()
		end
	end, { enabled })
	return if legacy then rot else spinRot
end

local function RarityCard(props: Props)
	local st = Tokens.Rarity[props.rarity]
	local size = props.size or Vector2.new(150, 185)
	local W, H = size.X, size.Y
	local stripH = math.floor(H * (props.stripFrac or 0.3))
	local big = props.nameSize ~= nil
	local rarSize = props.rarSize or 13
	local nameSize = props.nameSize or 18
	-- big: слово редкости + имя по центру полосы по вертикали
	local labTop = if big then math.floor((stripH - (rarSize + nameSize + 4)) / 2) else math.floor(stripH * 0.16)
	local locked = props.locked == true
	local mythic = props.rarity == "Mythic"
	-- Studio-замер «до/после» v2: workspace.BA_PerfLegacy = true / "v2" — арт снова CanvasGroup
	local flatArt = props.flatArt == true
		and not (RunService:IsStudio() and (workspace:GetAttribute("BA_PerfLegacy") == true or workspace:GetAttribute("BA_PerfLegacy") == "v2"))

	local hov, hovM = Motion.useMotor(0)
	local sc, scM = Motion.useMotor(1)
	local ap, apM = Motion.useMotor(if props.appearIndex then 0 else 1)
	React.useEffect(function()
		if not props.appearIndex then
			return nil
		end
		local th = task.delay(math.min(props.appearIndex * Motion.D.stagger * 0.6, 0.45), function()
			Motion.spring(apM, 1, "hover")
		end)
		return function()
			pcall(task.cancel, th)
		end
	end, {})
	local spin = useSpin(mythic)

	-- loadfix 22.11 (Daniil): как в RA — маленькое слово редкости цветом редкости, под ним имя; тип предмета не пишем
	local labelText = string.upper(props.rarity)
	local priced = props.price ~= nil and locked
	local lockY = if priced then 0.2 else 0.36 -- с ценой замок выше: цена под ним, «+VFX» — у нижнего края арта

	local whiteFrame = props.equipped or props.selected
	-- ui-fix4: выбор / «надет» больше не щёлкают мгновенно: белая рамка перетекает (Motion.D.color),
	-- зелёная внутренняя рамка проявляется, ярлык EQUIPPED выпрыгивает пружиной pop
	local selB = Motion.useAnimated(if whiteFrame then 1 else 0, Motion.D.color)
	local eqB = Motion.useAnimated(if props.equipped then 1 else 0, Motion.D.color)
	local eqPop = Motion.useAnimated(if props.equipped then 1 else 0, nil, "pop")
	local strokeColor = React.joinBindings({ h = hov, s = selB }):map(function(v: any)
		return st.frame:Lerp(Tokens.C.white, math.max(v.h, v.s))
	end)

	return e("Frame", {
		Name = "Card_" .. props.name,
		Size = UDim2.fromOffset(W, H),
		Position = props.position,
		BackgroundTransparency = 1,
		LayoutOrder = props.layoutOrder,
	}, {
		Hit = e("TextButton", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = React.joinBindings({ h = hov, a = ap }):map(function(v: any)
				return UDim2.new(0.5, 0, 0.5, -4 * v.h + 14 * (1 - v.a))
			end),
			Visible = ap:map(function(a: number)
				return a > 0.02
			end),
			Size = UDim2.fromScale(1, 1),
			BackgroundColor3 = st.dark,
			BorderSizePixel = 0,
			Text = "",
			AutoButtonColor = false,
			[React.Event.MouseEnter] = function()
				Motion.to(hovM, 1, Motion.D.cardHover)
				Motion.hover(scM, 1.03)
			end,
			[React.Event.MouseLeave] = function()
				Motion.to(hovM, 0, Motion.D.cardHover)
				Motion.hover(scM, 1)
			end,
			[React.Event.MouseButton1Down] = function()
				Motion.press(scM, 0.97)
			end,
			[React.Event.MouseButton1Up] = function()
				Motion.release(scM, 1.03)
			end,
			[React.Event.Activated] = function()
				if props.onClick and not Scroll.clickBlocked() then
					props.onClick()
				end
			end,
		}, {
			Scale = e("UIScale", {
				Scale = React.joinBindings({ s = sc, a = ap }):map(function(v: any)
					return v.s * (0.9 + 0.1 * v.a)
				end),
			}),
			Corner = e("UICorner", { CornerRadius = UDim.new(0, Tokens.R.card) }),
			Stroke = e("UIStroke", {
				Color = if mythic and not whiteFrame then Color3.new(1, 1, 1) else strokeColor,
				Thickness = selB:map(function(v: number)
					return 2.5 + 0.5 * v
				end),
				ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
			}, {
				Rainbow = if mythic and not whiteFrame
					then e("UIGradient", {
						Color = Tokens.Rainbow,
						Rotation = spin,
					})
					else nil,
			}),
			-- Арт (CanvasGroup — скруглённое отсечение лучей; flatArt — Frame с прямоугольной обрезкой)
			Art = e(if flatArt then "Frame" else "CanvasGroup", {
				Size = UDim2.new(1, 0, 1, -stripH + 10),
				ZIndex = 0, -- арт всегда под 3D-ножом (порядок одинаковых ZIndex не гарантирован)
				BackgroundTransparency = 1,
				BorderSizePixel = 0,
				GroupTransparency = if flatArt then nil else 0,
				ClipsDescendants = if flatArt then true else nil,
			}, {
				Corner = e("UICorner", { CornerRadius = UDim.new(0, Tokens.R.card) }),
				Base = e("Frame", {
					Size = UDim2.fromScale(1, 1),
					BackgroundColor3 = Color3.new(1, 1, 1),
					BorderSizePixel = 0,
					ZIndex = 0,
				}, {
					-- flatArt: Frame не скругляет детей — скругляем сам фон
					Corner = if flatArt then e("UICorner", { CornerRadius = UDim.new(0, Tokens.R.card) }) else nil,
					Grad = e("UIGradient", {
						Rotation = 90,
						Color = if locked
							then ColorSequence.new(st.artBot, st.artBot:Lerp(Color3.new(0, 0, 0), 0.35))
							else ColorSequence.new(st.artTop, st.artBot),
					}),
				}),
				Glow = e("ImageLabel", {
					AnchorPoint = Vector2.new(0.5, 0.5),
					Position = UDim2.fromScale(0.5, 0.42),
					Size = UDim2.fromOffset(W * 1.3, W * 1.3),
					BackgroundTransparency = 1,
					Image = Tokens.Tex.glow,
					ImageTransparency = if locked then 0.85 else 0.55,
				}),
				Rays = if st.rays and not locked
					then e("ImageLabel", {
						AnchorPoint = Vector2.new(0.5, 0.5),
						Position = UDim2.fromScale(0.5, 0.45),
						Size = UDim2.fromOffset(W * 2, W * 2),
						BackgroundTransparency = 1,
						Image = Tokens.Tex.sunburst,
						ImageTransparency = 0.72,
					})
					else nil,
				Item = if props.knife then nil else e("ImageLabel", {
					AnchorPoint = Vector2.new(0.5, 0.5),
					Position = UDim2.fromScale(0.5, 0.45),
					Size = UDim2.fromOffset(W * (props.imageScale or 0.8), W * (props.imageScale or 0.8)),
					BackgroundTransparency = 1,
					Image = props.image or Tokens.Icon.knife,
					ImageColor3 = if locked then Color3.fromRGB(110, 60, 70) else Color3.new(1, 1, 1),
					ImageTransparency = if locked then 0.45 else 0,
					ScaleType = Enum.ScaleType.Fit,
				}),
				Year = if props.year
					then e("TextLabel", {
						AnchorPoint = Vector2.new(1, 1),
						Position = UDim2.new(1, -8, 1, -18),
						Size = UDim2.fromOffset(50, 18),
						BackgroundTransparency = 1,
						FontFace = Tokens.Font.ExtraBold,
						Text = props.year,
						TextSize = 14,
						TextColor3 = Color3.new(1, 1, 1),
						TextTransparency = 0.55,
						TextXAlignment = Enum.TextXAlignment.Right,
					})
					else nil,
			}),
			-- Настоящий нож (3D) поверх арта, под полосой и замком
			Knife3D = if props.knife
				then e(KnifeViewport, {
					knife = props.knife,
					size = UDim2.new(1, -8, 1, -stripH + 2),
					position = UDim2.fromOffset(4, 0),
					transparency = if locked then 0.45 else 0,
					zoom = props.imageScale and props.imageScale / 0.8 or 1,
					fit = true, -- loadfix: нож заполняет кадр арта по габаритам (запас под покачивание — в KnifeViewport)
					zIndex = 1,
					live = props.live,
					noHover = props.noHover,
					pin = props.pin,
				})
				else nil,
			-- ui-fix4: «+VFX» с 3D-искрой (Kit.VfxBadge) — тёмная полупрозрачная плашка слева у нижнего края арта, как в RA
			Fx = if props.fx
				then e(VfxBadge.Badge, {
					position = UDim2.fromOffset(8, H - stripH - 6), -- над нижней полосой, поверх 3D-ножа
					height = math.clamp(math.floor(H * 0.13 + 0.5), 20, 30),
					zIndex = 3,
				})
				else nil,
			-- Замок (в кольце при наведении)
			Lock = if locked
				then e("Frame", {
					AnchorPoint = Vector2.new(0.5, 0.5),
					Position = UDim2.fromScale(0.5, lockY),
					Size = UDim2.fromOffset(64, 64),
					BackgroundTransparency = 1,
					ZIndex = 3,
				}, {
					Corner = e("UICorner", { CornerRadius = UDim.new(0.5, 0) }),
					Ring = e("UIStroke", {
						Color = Tokens.C.white,
						Thickness = 2,
						Transparency = hov:map(function(h: number)
							return 1 - 0.55 * h
						end),
					}),
					Icon = e("ImageLabel", {
						AnchorPoint = Vector2.new(0.5, 0.5),
						Position = UDim2.fromScale(0.5, 0.5),
						Size = UDim2.fromOffset(38, 38),
						BackgroundTransparency = 1,
						Image = Tokens.Icon.lock,
					}),
				})
				else nil,
			Price = if props.price and locked
				then e("Frame", {
					AnchorPoint = Vector2.new(0.5, 0),
					Position = UDim2.new(0.5, 0, lockY, 33), -- под замком
					Size = UDim2.fromOffset(0, 32),
					AutomaticSize = Enum.AutomaticSize.X,
					BackgroundTransparency = 1,
					ZIndex = 3,
				}, {
					L = e("UIListLayout", {
						FillDirection = Enum.FillDirection.Horizontal,
						VerticalAlignment = Enum.VerticalAlignment.Center,
						Padding = UDim.new(0, 2),
						SortOrder = Enum.SortOrder.LayoutOrder,
					}),
					I = if props.price.icon
						then e("ImageLabel", {
							Size = UDim2.fromOffset(30, 30),
							BackgroundTransparency = 1,
							Image = props.price.icon,
							LayoutOrder = 1,
							ZIndex = 3,
						})
						else nil,
					T = e("TextLabel", {
						Size = UDim2.fromOffset(0, 30),
						AutomaticSize = Enum.AutomaticSize.X,
						BackgroundTransparency = 1,
						FontFace = Tokens.Font.ExtraBold,
						Text = props.price.text,
						TextSize = 25, -- loadfix: как цена RA (прописная 14 px на 1009 → 25), было 16
						TextColor3 = props.price.color or Tokens.C.white,
						LayoutOrder = 2,
						ZIndex = 3,
					}, { S = e("UIStroke", { Color = Tokens.C.outline, Thickness = 2.5 }) }),
				})
				else nil,
			-- Нижняя полоса
			Strip = e("Frame", {
				AnchorPoint = Vector2.new(0, 1),
				Position = UDim2.fromScale(0, 1),
				Size = UDim2.new(1, 0, 0, stripH),
				BackgroundColor3 = Tokens.C.cardBottom,
				BorderSizePixel = 0,
				ZIndex = 2,
			}, {
				Corner = e("UICorner", { CornerRadius = UDim.new(0, Tokens.R.card) }),
				Square = e("Frame", {
					Size = UDim2.new(1, 0, 0, 12),
					BackgroundColor3 = Tokens.C.cardBottom,
					BorderSizePixel = 0,
				}),
				Rar = e("TextLabel", {
					Position = UDim2.fromOffset(0, labTop),
					Size = UDim2.new(1, 0, 0, rarSize + 1),
					BackgroundTransparency = 1,
					FontFace = Tokens.Font.ExtraBold,
					Text = Tokens.spaced(labelText),
					TextSize = rarSize, -- RA: прописная 7 px (кадр 1009) → 12,5 → 13, не мельче RA (ui-polish)
					TextColor3 = st.labelHi,
					ZIndex = 3,
				}, { S = if big then e("UIStroke", { Color = Tokens.C.outline, Thickness = 1.5 }) else nil }),
				ItemName = if big
					then e("TextLabel", {
						-- case-smooth: крупное имя по центру; длинное ужимается (TextScaled до 70 %), а не режется «…»
						Position = UDim2.fromOffset(6, labTop + rarSize + 4),
						Size = UDim2.new(1, -12, 0, nameSize),
						BackgroundTransparency = 1,
						FontFace = Tokens.Font.ExtraBold,
						Text = props.name,
						TextScaled = true,
						TextColor3 = Tokens.C.white,
						ZIndex = 3,
					}, {
						C = e("UITextSizeConstraint", { MaxTextSize = nameSize, MinTextSize = math.floor(nameSize * 0.7) }),
						S = e("UIStroke", { Color = Tokens.C.outline, Thickness = 2 }),
					})
					else e("TextLabel", {
					Position = UDim2.fromOffset(0, labTop + 15),
					Size = UDim2.new(1, -8, 0, 22),
					AnchorPoint = Vector2.new(0, 0),
					BackgroundTransparency = 1,
					FontFace = Tokens.Font.ExtraBold,
					Text = props.name,
					TextSize = 18, -- RA: прописная 10 px → 18 (ui-polish)
					TextColor3 = Tokens.C.white,
					TextTruncate = Enum.TextTruncate.AtEnd,
					ZIndex = 3,
				}, { Pad = e("UIPadding", { PaddingLeft = UDim.new(0, 8) }) }),
			}),
			-- Внутренняя зелёная рамка надетого
			EquipFrame = e("Frame", {
					AnchorPoint = Vector2.new(0.5, 0.5),
					Position = UDim2.fromScale(0.5, 0.5),
					Size = UDim2.new(1, -6, 1, -6),
					BackgroundTransparency = 1,
					ZIndex = 4,
				}, {
					Corner = e("UICorner", { CornerRadius = UDim.new(0, Tokens.R.card - 2) }),
					Stroke = e("UIStroke", {
						Color = Tokens.C.equipped,
						Thickness = 3,
						Transparency = eqB:map(function(v: number)
							return 1 - v
						end),
					}),
				}),
			EquipTag = e("Frame", {
					Visible = eqPop:map(function(v: number)
						return v > 0.02
					end),
					AnchorPoint = Vector2.new(0.5, 0.5), -- pop от центра ярлыка (прежний угол 4,6)
					Position = UDim2.fromOffset(43, 18),
					Size = UDim2.fromOffset(78, 24),
					Rotation = -4,
					BackgroundColor3 = Color3.new(1, 1, 1),
					BorderSizePixel = 0,
					ZIndex = 5,
				}, {
					Corner = e("UICorner", { CornerRadius = UDim.new(0, 6) }),
					Pop = e("UIScale", {
						Scale = eqPop:map(function(v: number)
							return math.max(v, 0)
						end),
					}),
					Grad = e("UIGradient", {
						Rotation = 90,
						Color = ColorSequence.new(Color3.fromHex("#8AF04A"), Color3.fromHex("#4CC81A")),
					}),
					Stroke = e("UIStroke", { Color = Color3.fromHex("#2B830D"), Thickness = 1.5 }),
					T = e("TextLabel", {
						Size = UDim2.fromScale(1, 1),
						BackgroundTransparency = 1,
						FontFace = Tokens.Font.ExtraBold,
						Text = "EQUIPPED",
						TextSize = 13,
						TextColor3 = Tokens.C.white,
						ZIndex = 6,
					}, { S = e("UIStroke", { Color = Color3.fromHex("#2B830D"), Thickness = 1.5 }) }),
				}),
		}),
	})
end

return RarityCard
