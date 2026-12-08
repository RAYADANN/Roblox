--!strict
-- RA C3: киллфид справа сверху. Строка (выравнивание вправо): [огонь ×N у серии убийцы] [убийца — таблетка
-- с шевроном справа: белая / золотая, если убийца я] [чип оружия: белый силуэт ножа] [жертва — тёмная / красная,
-- если жертва я]. Хедшот (coder-hs 27.11): в чипе оружия справа от ножа — мишень Tokens.Icon.target, чип шире. Новая строка: старые съезжают вниз (0,08 Quad Out), новая собирается слева направо
-- (убийца → оружие → жертва, итого 0,2 с). Через 5 с строка гаснет за 0,3 с. До 4 строк.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)

local ArenaTypes = require(script.Parent.Parent.Parent.arena.ArenaTypes)
local Kit = require(script.Parent.Parent.kit)
local HudKit = require(script.Parent.HudKit)

local e = React.createElement
local Tokens = Kit.Tokens
local C = HudKit.C

-- RA (27_match_hud / k10): строка 3,7 % высоты экрана = 40. Daniil 22.11: на телефоне мелко — строка 50,
-- текст 24, огонь серии 66 (налезает на строку), силуэт ножа 66×24
local ROW_H = 50
local GAP = 8
local LIFE = 5.0
local FADE = 0.3
local MAX_ROWS = 4

local function Pill(p: { text: string, bg: Color3, bgAlpha: number, fg: Color3, chevron: boolean, vis: any, order: number, z: number? })
	local bgT = HudKit.map(p.vis, function(v)
		return HudKit.tr(p.bgAlpha, v)
	end)
	return e("Frame", {
		Size = UDim2.fromOffset(0, ROW_H),
		AutomaticSize = Enum.AutomaticSize.X,
		BackgroundColor3 = p.bg,
		BackgroundTransparency = bgT,
		BorderSizePixel = 0,
		LayoutOrder = p.order,
		ZIndex = p.z or 1,
	}, {
		Corner = e("UICorner", { CornerRadius = UDim.new(0, 7) }),
		Pad = e("UIPadding", {
			PaddingLeft = UDim.new(0, 16),
			PaddingRight = UDim.new(0, if p.chevron then 12 else 16),
		}),
		T = e(HudKit.Text, {
			text = p.text,
			size = 24,
			color = p.fg,
			vis = p.vis,
			box = UDim2.new(0, 0, 1, 0),
			z = 2,
		}),
		-- шеврон: «нос» таблетки справа (повёрнутый квадрат того же цвета)
		Nose = if p.chevron
			then e("Frame", {
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.new(1, 3, 0.5, 0),
				Size = UDim2.fromOffset(34, 34),
				Rotation = 45,
				BackgroundColor3 = p.bg,
				BackgroundTransparency = bgT,
				BorderSizePixel = 0,
			}, { C = e("UICorner", { CornerRadius = UDim.new(0, 4) }) })
			else nil,
	})
end

local function Row(props: { entry: ArenaTypes.FeedEntry, index: number, clock: any })
	local y, yM = Kit.Motion.useMotor(props.index * (ROW_H + GAP))
	local first = React.useRef(true)
	React.useEffect(function()
		if first.current then
			first.current = false
			return
		end
		Kit.Motion.to(yM, props.index * (ROW_H + GAP), 0.08)
	end, { props.index })
	local en = props.entry
	local killerYou = en.killerIsYou == true
	local victimYou = en.victimIsYou == true
	local at = en.at
	local function segVis(t0: number, d: number)
		return props.clock:map(function(now: number)
			local age = now - at
			local outV = if age > LIFE then 1 - HudKit.ease((age - LIFE) / FADE, Enum.EasingStyle.Linear) else 1
			return math.min(HudKit.seg(age, t0, d), outV)
		end)
	end
	local vK = segVis(0, 0.07)
	local vW = segVis(0.07, 0.06)
	local vV = segVis(0.13, 0.07)
	local streak = en.killerStreak or 0
	local head = en.headshot == true
	return e("Frame", {
		Name = "Feed" .. en.id,
		AnchorPoint = Vector2.new(1, 0),
		Position = y:map(function(v: number)
			return UDim2.new(1, 0, 0, v)
		end),
		Size = UDim2.fromOffset(0, ROW_H),
		AutomaticSize = Enum.AutomaticSize.X,
		BackgroundTransparency = 1,
	}, {
		L = e("UIListLayout", {
			FillDirection = Enum.FillDirection.Horizontal,
			HorizontalAlignment = Enum.HorizontalAlignment.Right,
			VerticalAlignment = Enum.VerticalAlignment.Center,
			Padding = UDim.new(0, 6),
			SortOrder = Enum.SortOrder.LayoutOrder,
		}),
		Fire = if streak >= 2
			then e("Frame", {
				Size = UDim2.fromOffset(58, ROW_H),
				BackgroundTransparency = 1,
				LayoutOrder = 0,
			}, {
				I = e("ImageLabel", {
					AnchorPoint = Vector2.new(0.5, 0.5),
					Position = UDim2.fromScale(0.5, 0.5),
					Size = UDim2.fromOffset(66, 66),
					BackgroundTransparency = 1,
					Image = Tokens.Icon.fire,
					ImageTransparency = vK:map(function(v: number)
						return 1 - v
					end),
				}),
				N = e(HudKit.Text, {
					text = tostring(streak),
					size = 26,
					font = Tokens.Font.Heavy,
					stroke = 2.5,
					vis = vK,
					anchor = Vector2.new(0.5, 0.5),
					position = UDim2.fromScale(0.5, 0.62),
				}),
			})
			else nil,
		Killer = e(Pill, {
			text = en.killerName,
			bg = if killerYou then C.gold else C.white,
			bgAlpha = 0,
			fg = Tokens.C.textDark,
			chevron = true,
			vis = vK,
			order = 1,
			z = 2, -- нос таблетки поверх чипа оружия
		}),
		Weapon = e("Frame", {
			Size = UDim2.fromOffset(if head then 128 else 92, ROW_H),
			ZIndex = 1,
			BackgroundColor3 = C.chipDark,
			BackgroundTransparency = vW:map(function(v: number)
				return HudKit.tr(0.2, v)
			end),
			BorderSizePixel = 0,
			LayoutOrder = 2,
		}, {
			Corner = e("UICorner", { CornerRadius = UDim.new(0, 6) }),
			Pad = e("UIPadding", { PaddingLeft = UDim.new(0, 14) }), -- место под нос таблетки убийцы
			G = e("ImageLabel", {
				AnchorPoint = if head then Vector2.new(0, 0.5) else Vector2.new(0.5, 0.5),
				Position = if head then UDim2.new(0, 2, 0.5, 0) else UDim2.fromScale(0.5, 0.5),
				Size = UDim2.fromOffset(66, 24),
				BackgroundTransparency = 1,
				Image = Tokens.Icon.knife_glyph,
				ScaleType = Enum.ScaleType.Fit,
				ImageTransparency = vW:map(function(v: number)
					return 1 - v
				end),
			}),
			HS = if head
				then e("ImageLabel", {
					Name = "Headshot",
					AnchorPoint = Vector2.new(1, 0.5),
					Position = UDim2.new(1, -6, 0.5, 0),
					Size = UDim2.fromOffset(34, 34),
					BackgroundTransparency = 1,
					Image = Tokens.Icon.target,
					ScaleType = Enum.ScaleType.Fit,
					ImageTransparency = vW:map(function(v: number)
						return 1 - v
					end),
				})
				else nil,
		}),
		Victim = e(Pill, {
			text = en.victimName,
			bg = if victimYou then C.victimRed else Color3.fromHex("#14161C"),
			bgAlpha = if victimYou then 0 else 0.4,
			fg = C.white,
			chevron = false,
			vis = vV,
			order = 3,
		}),
	})
end

export type Props = { feed: { ArenaTypes.FeedEntry }, clock: any, position: UDim2 }

local function KillFeed(props: Props)
	local rows: { [string]: any } = {}
	for i = 1, math.min(MAX_ROWS, #props.feed) do
		local en = props.feed[i]
		rows["r" .. en.id] = e(Row, { entry = en, index = i - 1, clock = props.clock })
	end
	return e("Frame", {
		Name = "KillFeed",
		AnchorPoint = Vector2.new(1, 0),
		Position = props.position,
		Size = UDim2.fromOffset(940, MAX_ROWS * (ROW_H + GAP)),
		BackgroundTransparency = 1,
	}, rows)
end

return KillFeed
